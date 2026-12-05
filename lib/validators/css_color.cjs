// Parse one complete, single-line color value. Node is already required by the
// CMS syntax validators; neither this parser nor CSS Tree launches a browser.
const fs = require("node:fs");
const tree = require("css-tree");
const { utils } = require("@asamuzakjp/css-color");

class InvalidColor extends Error {}

const variableFunctions = new Set([
  "var", "rgb", "rgba", "hsl", "hsla", "hwb", "lab", "lch", "oklab", "oklch",
  "color", "color-mix", "light-dark", "contrast-color", "device-cmyk", "alpha"
]);

function valid(value) {
  if (!value.trim() || /[\u0000-\u001f\u007f]/u.test(value)) return false;

  // CSS parsers recover from missing closing delimiters at EOF. Stored inline
  // values must be complete, so check the tokenizer's delimiters before parsing.
  let depth = 0;
  const types = tree.tokenTypes;

  tree.tokenize(value, (type, start, end) => {
    if (type === types.Function || type === types.LeftParenthesis) depth++;
    if (type === types.RightParenthesis && --depth < 0) throw new InvalidColor("Unbalanced color");
    if ([types.Semicolon, types.LeftCurlyBracket, types.RightCurlyBracket,
      types.LeftSquareBracket, types.RightSquareBracket, types.BadString,
      types.BadUrl, types.String, types.Url].includes(type)) throw new InvalidColor("Not a color value");
    if (type === types.Delim && value.slice(start, end) === "!") throw new InvalidColor("Not a color value");
    if (type === types.Comment && !value.slice(start, end).endsWith("*/")) throw new InvalidColor("Unclosed comment");
  });

  if (depth !== 0) return false;

  const ast = tree.parse(value, {
    context: "value", parseCustomProperty: true,
    onParseError(error) { throw error; }
  });

  // A color is one keyword, hash or function, never a sequence of values.
  if (ast.children.size !== 1) return false;

  let variable = false;

  tree.walk(ast, node => {
    if (node.type === "Raw") throw new InvalidColor("Unparsed color");
    if (node.type === "Function" && node.name.toLowerCase() === "var") {
      const first = node.children.first;

      if (first?.type !== "Identifier" || !tree.isCustomProperty(first.name) || first.name.length <= 2) {
        throw new InvalidColor("Invalid custom property name");
      }

      variable = true;
    }
  });

  if (variable) {
    // CSS defers type checking until substitution. A syntactically valid var()
    // (including its fallback) is not a promise of a valid computed color.
    const first = ast.children.first;

    return first.type === "Function" && variableFunctions.has(first.name.toLowerCase());
  }

  // CSS Tree covers system/CSS-wide keywords; css-color additionally understands
  // relative colors. Neither requires a DOM or resolves author variables here.
  return Boolean(tree.lexer.matchProperty("color", ast).matched) || utils.isColor(value);
}

const source = fs.readFileSync(0, "utf8");

try {
  process.stdout.write(valid(source) ? "true" : "false");
} catch (error) {
  if (error instanceof InvalidColor || error.name === "SyntaxError") {
    process.stdout.write("false");
  } else {
    throw error;
  }
}
