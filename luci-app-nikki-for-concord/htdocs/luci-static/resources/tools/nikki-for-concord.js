'use strict';
'require baseclass';
'require uci';
'require fs';
'require rpc';
'require request';

const callRCList = rpc.declare({
    object: 'rc',
    method: 'list',
    params: ['name'],
    expect: { '': {} }
});

const callRCInit = rpc.declare({
    object: 'rc',
    method: 'init',
    params: ['name', 'action'],
    expect: { '': {} }
});

const callFileWrite = rpc.declare({
    object: 'file',
    method: 'write',
    params: ['path', 'data', 'append', 'mode']
});

const callNikkiVersion = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'version',
    expect: { '': {} }
});

const callNikkiProfile = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'profile',
    params: ['defaults'],
    expect: { '': {} }
});

const callNikkiUpdateSubscription = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'update_subscription',
    params: ['section_id'],
    expect: { '': {} }
});

const callNikkiUpdateCore = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'update_core',
    expect: { '': {} }
});

const callNikkiUpdateDashboard = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'update_dashboard',
    expect: { '': {} }
});

const callNikkiGetIdentifiers = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'get_identifiers',
    expect: { '': {} }
});

const callNikkiDebug = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'debug',
    expect: { '': {} }
});

const callNikkiMitmCa = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'mitm_ca',
    expect: { '': {} }
});

const callNikkiGenerateMitmCa = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'mitm_generate_ca',
    params: ['force'],
    expect: { '': {} }
});

const callNikkiImportMitmModule = rpc.declare({
    object: 'luci.nikki_for_concord',
    method: 'mitm_import_module',
    params: ['url'],
    expect: { '': {} }
});

const homeDir = '/etc/nikki-for-concord';
const dashboardPath = '/ui/';
const profilesDir = `${homeDir}/profiles`;
const subscriptionsDir = `${homeDir}/subscriptions`;
const mixinFilePath = `${homeDir}/mixin.yaml`;
const mixinScriptPath = `${homeDir}/mixin.js`;
const runDir = `${homeDir}/run`;
const runProfilePath = `${runDir}/config.yaml`;
const providersDir = `${runDir}/providers`;
const ruleProvidersDir = `${providersDir}/rule`;
const proxyProvidersDir = `${providersDir}/proxy`;
const logDir = `/var/log/nikki-for-concord`;
const appLogPath = `${logDir}/app.log`;
const coreLogPath = `${logDir}/core.log`;
const debugLogPath = `${logDir}/debug.log`;
const nftDir = `${homeDir}/nftables`;

return baseclass.extend({
    homeDir: homeDir,
    profilesDir: profilesDir,
    subscriptionsDir: subscriptionsDir,
    mixinFilePath: mixinFilePath,
    mixinScriptPath: mixinScriptPath,
    runDir: runDir,
    runProfilePath: runProfilePath,
    ruleProvidersDir: ruleProvidersDir,
    proxyProvidersDir: proxyProvidersDir,
    appLogPath: appLogPath,
    coreLogPath: coreLogPath,
    debugLogPath: debugLogPath,

    status: async function () {
        return (await callRCList('nikki-for-concord'))?.['nikki-for-concord']?.running;
    },

    reload: function () {
        return callRCInit('nikki-for-concord', 'reload');
    },

    restart: function () {
        return callRCInit('nikki-for-concord', 'restart');
    },

    writefile: function (path, data, mode) {
        data = (data != null) ? String(data) : '';
        mode = (mode != null) ? mode : 0o644;

        const encoder = new TextEncoder();
        const decoder = new TextDecoder();
        const chunkSize = 8 * 1024;

        const bytes = encoder.encode(data);

        if (bytes.length <= chunkSize) {
            return callFileWrite(path, data, false, mode);
        }

        let promise = Promise.resolve();
        for(let offset = 0; offset < bytes.length; offset += chunkSize) {
            const chunkStart = offset;
            const chunkEnd = Math.min(offset + chunkSize, bytes.length);
            const isLastChunk = chunkEnd === bytes.length;
            const chunkBytes = bytes.slice(chunkStart, chunkEnd);
            const chunk = decoder.decode(chunkBytes, { stream: !isLastChunk });
            const append = offset > 0;
            promise = promise.then(() => callFileWrite(path, chunk, append, mode));
        }

        return promise;
    },

    version: function () {
        return callNikkiVersion();
    },

    profile: function (defaults) {
        return callNikkiProfile(defaults);
    },

    updateSubscription: function (section_id) {
        return callNikkiUpdateSubscription(section_id);
    },

    updateCore: function () {
        return callNikkiUpdateCore();
    },

    updateDashboard: function () {
        return callNikkiUpdateDashboard();
    },

    openDashboard: async function () {
        const profile = await callNikkiProfile({
            'external-controller': null
        });
        const apiListen = profile['external-controller'];
        if (!apiListen) {
            return Promise.reject('API has not been configured');
        }

        const port = apiListen.substring(apiListen.lastIndexOf(':') + 1);
        const url = `http://${window.location.hostname}:${port}${dashboardPath}`;
        setTimeout(function () { window.open(url, '_blank') }, 0);

        return Promise.resolve();
    },

    getIdentifiers: function () {
        return callNikkiGetIdentifiers();
    },

    listProfiles: function () {
        return L.resolveDefault(fs.list(this.profilesDir), []);
    },

    listRuleProviders: function () {
        return L.resolveDefault(fs.list(this.ruleProvidersDir), []);
    },

    listProxyProviders: function () {
        return L.resolveDefault(fs.list(this.proxyProvidersDir), []);
    },

    getAppLog: function () {
        return L.resolveDefault(fs.read_direct(this.appLogPath));
    },

    getCoreLog: function () {
        return L.resolveDefault(fs.read_direct(this.coreLogPath));
    },

    clearAppLog: function () {
        return this.writefile(this.appLogPath, '');
    },

    clearCoreLog: function () {
        return this.writefile(this.coreLogPath, '');
    },

    debug: function () {
        return callNikkiDebug();
    },

    mitmCa: function () {
        return callNikkiMitmCa();
    },

    generateMitmCa: function (force) {
        return callNikkiGenerateMitmCa(force);
    },

    importMitmModule: function (url) {
        return callNikkiImportMitmModule(url);
    },
})
