#!/usr/bin/ucode

'use strict';

import { readfile } from 'fs';

const work_dir = '/var/run/nikki-for-concord/mixin-script';
const source = json(readfile(work_dir + '/source.json'));
const baseline = json(readfile(work_dir + '/baseline.json'));
const result = json(readfile(work_dir + '/result.json'));

function is_map(value) {
	return value != null && type(value) == 'object';
}

function is_array(value) {
	return value != null && type(value) == 'array';
}

function equal(a, b) {
	if (a == b) {
		return true;
	}
	if (type(a) != type(b)) {
		return false;
	}
	if (is_array(a)) {
		if (length(a) != length(b)) {
			return false;
		}
		for (let i = 0; i < length(a); i++) {
			if (!equal(a[i], b[i])) {
				return false;
			}
		}
		return true;
	}
	if (is_map(a)) {
		const a_keys = keys(a);
		const b_keys = keys(b);
		if (length(a_keys) != length(b_keys)) {
			return false;
		}
		for (let key in a_keys) {
			if (!(key in b) || !equal(a[key], b[key])) {
				return false;
			}
		}
		return true;
	}
	return false;
}

// Diff two documents as an RFC 7386 merge patch. null deletes a key.
function diff(base, final) {
	if (is_map(base) && is_map(final)) {
		const patch = {};
		let changed = false;
		for (let key in keys(final)) {
			if (key in base) {
				const item = diff(base[key], final[key]);
				if (item[0]) {
					patch[key] = item[1];
					changed = true;
				}
			} else {
				patch[key] = final[key];
				changed = true;
			}
		}
		for (let key in keys(base)) {
			if (!(key in final)) {
				patch[key] = null;
				changed = true;
			}
		}
		return [changed, patch];
	}
	if (!equal(base, final)) {
		return [true, final];
	}
	return [false, null];
}

function apply(source, patch) {
	if (!is_map(patch)) {
		return patch;
	}
	if (!is_map(source)) {
		source = {};
	}
	for (let key in keys(patch)) {
		if (patch[key] == null) {
			delete source[key];
		} else if (is_map(patch[key])) {
			source[key] = apply(source[key], patch[key]);
		} else {
			source[key] = patch[key];
		}
	}
	return source;
}

const patch = diff(baseline, result);
print(patch[0] ? apply(source, patch[1]) : source);
