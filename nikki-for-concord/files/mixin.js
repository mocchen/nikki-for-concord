// Mixin script for Nikki for Concord.
// Runs after the LuCI mixin options and mixin.yaml, before the core starts.
// Executed by the plugin with QuickJS; the core's recipe support is not used.
// It receives the complete profile as a JavaScript object and must return it.
function main(config) {
    // Example:
    // config.rules = ["DOMAIN-SUFFIX,example.com,DIRECT"].concat(config.rules || []);
    return config;
}
