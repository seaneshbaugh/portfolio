const css = require("css");
const source = require("node:fs").readFileSync(0, "utf8");
const parsed = css.parse(source, { silent: true });

process.stdout.write(JSON.stringify(parsed.stylesheet.parsingErrors.map(error => error.message)));
