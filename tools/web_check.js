const { spawn } = require("child_process");
const http = require("http");
const fs = require("fs");
const path = require("path");

const root = path.resolve(process.argv[2] || "build/prod");
const out = path.resolve(process.argv[3] || "build/web_check");
const seconds = Number(process.argv[4] || 60);
const EDGE = process.env.BROWSER_EXE || "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const TYPES = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm" };
const SHOT_EVERY = 5000;
const TAP_EVERY = 700;
const PLAY_BUTTON = { x: 270, y: 260 };
const CENTER = { x: 640, y: 360 };
const MENU_MS = 8000;
const GAP_MS = 200;

const HOOK = `(() => {
	window.__gaps = [];
	window.__frames = 0;
	let last = performance.now();
	const frame = () => {
		const now = performance.now();
		if (now - last > ${GAP_MS}) window.__gaps.push([Math.round(now), Math.round(now - last)]);
		last = now;
		window.__frames++;
		requestAnimationFrame(frame);
	};
	requestAnimationFrame(frame);
})()`;

const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

function serve() {
	const server = http.createServer((request, response) => {
		const name = request.url.split("?")[0];
		const file = path.join(root, path.normalize(name === "/" ? "/index.html" : name));
		if (!fs.existsSync(file)) {
			response.writeHead(404);
			return response.end();
		}
		response.writeHead(200, { "Content-Type": TYPES[path.extname(file)] || "application/octet-stream" });
		fs.createReadStream(file).pipe(response);
	});
	return new Promise((done) => server.listen(0, "127.0.0.1", () => done(server)));
}

async function connect(profile, log) {
	const portFile = path.join(profile, "DevToolsActivePort");
	for (let i = 0; i < 80 && !fs.existsSync(portFile); i++) await sleep(250);
	await sleep(300);
	const port = fs.readFileSync(portFile, "utf8").split("\n")[0];
	const pages = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
	const socket = new WebSocket(pages.find((page) => page.type === "page").webSocketDebuggerUrl);
	await new Promise((done) => (socket.onopen = done));
	const waiting = {};
	let id = 0;
	socket.onmessage = (event) => {
		const message = JSON.parse(event.data);
		if (message.id) return waiting[message.id](message.result);
		if (message.method === "Runtime.consoleAPICalled")
			log.push(`${message.params.type}: ${message.params.args.map((arg) => arg.value ?? arg.description).join(" ")}`);
		if (message.method === "Runtime.exceptionThrown")
			log.push(`error: ${message.params.exceptionDetails.exception?.description || message.params.exceptionDetails.text}`);
	};
	return (method, params = {}) =>
		new Promise((done) => {
			waiting[++id] = done;
			socket.send(JSON.stringify({ id, method, params }));
		});
}

async function main() {
	fs.mkdirSync(out, { recursive: true });
	const profile = fs.mkdtempSync(path.join(out, "profile_"));
	const server = await serve();
	const browser = spawn(EDGE, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`, "--no-first-run",
		"--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--mute-audio", "--window-size=1280,720", "about:blank"], { stdio: "ignore" });
	const log = [];
	try {
		const send = await connect(profile, log);
		await send("Runtime.enable");
		await send("Page.enable");
		await send("Page.addScriptToEvaluateOnNewDocument", { source: HOOK });
		await send("Emulation.setDeviceMetricsOverride", { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
		await send("Page.navigate", { url: `http://127.0.0.1:${server.address().port}/index.html` });
		const start = Date.now();
		let shots = 0;
		let shotAt = SHOT_EVERY;
		while (Date.now() - start < seconds * 1000) {
			await sleep(TAP_EVERY);
			const point = Date.now() - start < MENU_MS ? PLAY_BUTTON : CENTER;
			for (const type of ["mousePressed", "mouseReleased"])
				await send("Input.dispatchMouseEvent", { type, ...point, button: "left", clickCount: 1 });
			if (Date.now() - start > shotAt) {
				shotAt += SHOT_EVERY;
				const image = await send("Page.captureScreenshot", { format: "png" });
				fs.writeFileSync(path.join(out, `shot_${String(++shots).padStart(2, "0")}.png`), Buffer.from(image.data, "base64"));
			}
		}
		const gaps = await send("Runtime.evaluate", { expression: "JSON.stringify(window.__gaps)", returnByValue: true });
		const rate = await send("Runtime.evaluate", { expression: "window.__frames", returnByValue: true });
		const errors = log.filter((line) => /error|failed|invalid/i.test(line));
		console.log(`screenshots: ${shots} in ${out}`);
		console.log(`average fps (software rendering): ${(rate.result.value / seconds).toFixed(1)}`);
		console.log(`frames slower than ${GAP_MS} ms [at, length]: ${gaps.result.value}`);
		console.log(`errors: ${errors.length}\n${errors.join("\n")}`);
	} finally {
		fs.writeFileSync(path.join(out, "console.txt"), log.join("\n"));
		spawn("taskkill", ["/PID", String(browser.pid), "/T", "/F"], { stdio: "ignore" }).on("exit", () => {
			server.close();
			process.exit(0);
		});
	}
}

main();
