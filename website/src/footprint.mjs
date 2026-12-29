import fs from 'node:fs';

const { compiledCodeBytes } = JSON.parse(fs.readFileSync(new URL('./footprint.json', import.meta.url), 'utf8'));

/** Compiled code that Coim adds to an empty release app. */
export const addedMiB = (app) => `+${((compiledCodeBytes[app] - compiledCodeBytes.empty) / 1048576).toFixed(2)} MiB`;
