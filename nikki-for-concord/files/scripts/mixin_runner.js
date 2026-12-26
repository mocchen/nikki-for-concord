// qjs --std creates these globals; keep them here and remove them before running user code.
const __std = std;
const args = scriptArgs;
delete globalThis.std;
delete globalThis.os;
delete globalThis.bjson;
delete globalThis.scriptArgs;
delete globalThis.__loadScript;
if (args.length < 4) {
    __std.err.puts("usage: qjs -m mixin_runner.js <profile.json> <mixin.js> <result.json>\n");
    __std.exit(2);
}
const inputPath = args[1];
const scriptPath = args[2];
const outputPath = args[3];

function errorText(error) {
    if (error && typeof error === 'object') {
        const message = String(error);
        if (error.stack) {
            return message + "\n" + String(error.stack);
        }
        return message;
    }
    return String(error);
}

let logged = 0;
const consoleObject = {};
for (const level of ['log', 'info', 'warn', 'error', 'debug', 'trace']) {
    consoleObject[level] = (...values) => {
        if (logged >= 256) {
            return;
        }
        logged++;
        const parts = values.map((value) => {
            if (typeof value === 'string') {
                return value;
            }
            try {
                return JSON.stringify(value) ?? String(value);
            } catch (error) {
                return String(value);
            }
        });
        __std.err.puts(`[mixin ${level}] ${parts.join(' ')}\n`);
        __std.err.flush();
    };
}
globalThis.console = consoleObject;

const source = __std.loadFile(scriptPath);
if (source === null) {
    __std.err.puts(`Mixin script could not be read: ${scriptPath}\n`);
    __std.exit(1);
}

let main;
try {
    const make = new Function(`${source}\n;return (typeof main === 'function') ? main : undefined;`);
    main = make();
} catch (error) {
    __std.err.puts(`Mixin script error: ${errorText(error)}\n`);
    __std.exit(1);
}
if (typeof main !== 'function') {
    __std.err.puts('Mixin script does not define main()\n');
    __std.exit(1);
}

const inputText = __std.loadFile(inputPath);
if (inputText === null) {
    __std.err.puts(`Mixin script input could not be read: ${inputPath}\n`);
    __std.exit(1);
}
let config;
try {
    config = JSON.parse(inputText);
} catch (error) {
    __std.err.puts(`Mixin script input is not valid JSON: ${errorText(error)}\n`);
    __std.exit(1);
}
if (config === null || typeof config !== 'object' || Array.isArray(config)) {
    __std.err.puts('Mixin script input is not a profile object\n');
    __std.exit(1);
}

// Match the profile script input Concord's recipe made: empty containers for the sections a source left out.
const containers = [
    ['proxies', true],
    ['proxy-groups', true],
    ['rules', true],
    ['proxy-providers', false],
    ['rule-providers', false],
    ['dns', false],
    ['tun', false],
    ['sniffer', false],
    ['ntp', false],
    ['hosts', false],
    ['profile', false],
];
const injected = [];
for (const [key, isList] of containers) {
    if (!(key in config) || config[key] === null) {
        config[key] = isList ? [] : {};
        injected.push(key);
    }
}

// Nikki owns these fields. Keep the ones the merged profile had, and make the script unable to change them.
const hostKeys = [
    'external-controller',
    'secret',
    'external-controller-cors',
    'external-ui',
    'external-ui-name',
];
const hostOwned = [];
for (const key of hostKeys) {
    if (key in config) {
        hostOwned.push([key, JSON.parse(JSON.stringify(config[key]))]);
    }
}

let result;
try {
    result = main(config);
    if (result !== null && result !== undefined && typeof result.then === 'function') {
        result = await result;
    }
} catch (error) {
    __std.err.puts(`Mixin script error: ${errorText(error)}\n`);
    __std.exit(1);
}

// A null or undefined return keeps the original profile, including when main() changed its argument.
if (result === null || result === undefined) {
    __std.exit(0);
}

if (typeof result !== 'object' || Array.isArray(result)) {
    __std.err.puts('Mixin script main() did not return a configuration object\n');
    __std.exit(1);
}

for (const key of hostKeys) {
    delete result[key];
}
for (const [key, value] of hostOwned) {
    result[key] = value;
}

for (const key of injected) {
    const value = result[key];
    if (value === null || typeof value !== 'object') {
        continue;
    }
    if (Array.isArray(value) ? value.length === 0 : Object.keys(value).length === 0) {
        delete result[key];
    }
}

const output = JSON.stringify(result);
if (typeof output !== 'string') {
    __std.err.puts('Mixin script main() returned a value that is not JSON\n');
    __std.exit(1);
}
const file = __std.open(outputPath, 'w');
if (file === null) {
    __std.err.puts(`Mixin script result could not be written: ${outputPath}\n`);
    __std.exit(1);
}
file.puts(output);
file.close();
