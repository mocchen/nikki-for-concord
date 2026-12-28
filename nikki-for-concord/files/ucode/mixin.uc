#!/usr/bin/ucode

'use strict';

import { cursor } from 'uci';
import { connect } from 'ubus';
import { readfile, unlink, writefile } from 'fs';
import { uci_bool, uci_int, uci_array, trim_all } from '/etc/nikki-for-concord/ucode/include.uc';

const uci = cursor();
const ubus = connect();

const config = {};

const outbound_interface = uci.get('nikki-for-concord', 'mixin', 'outbound_interface');
const outbound_interface_status = ubus.call('network.interface', 'status', { 'interface': outbound_interface });
const outbound_device = outbound_interface_status?.l3_device ?? outbound_interface_status?.device ?? '';

config['log-level'] = uci.get('nikki-for-concord', 'mixin', 'log_level');
config['mode'] = uci.get('nikki-for-concord', 'mixin', 'mode');
config['find-process-mode'] = uci.get('nikki-for-concord', 'mixin', 'match_process');
config['interface-name'] = outbound_device;
config['ipv6'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'ipv6'));
config['unified-delay'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'unify_delay'));
config['tcp-concurrent'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'tcp_concurrent'));
config['disable-keep-alive'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'disable_tcp_keep_alive'));
config['keep-alive-idle'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'tcp_keep_alive_idle'));
config['keep-alive-interval'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'tcp_keep_alive_interval'));

const ui_path = uci.get('nikki-for-concord', 'mixin', 'ui_path') || 'ui';
config['external-ui'] = ui_path;
config['external-controller'] = uci.get('nikki-for-concord', 'mixin', 'api_listen');
config['secret'] = uci.get('nikki-for-concord', 'mixin', 'api_secret');

config['allow-lan'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'allow_lan'));
config['port'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'http_port'));
config['socks-port'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'socks_port'));
config['mixed-port'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'mixed_port'));
config['redir-port'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'redir_port'));
config['tproxy-port'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'tproxy_port'));

if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'authentication'))) {
	config['authentication'] = [];
	uci.foreach('nikki-for-concord', 'authentication', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		push(config['authentication'], `${section.username}:${section.password}`);
	});
}

config['tun'] = {};
config['tun']['enable'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'tun_enabled'));
config['tun']['device'] = uci.get('nikki-for-concord', 'mixin', 'tun_device');
config['tun']['mtu'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'tun_mtu'));
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'tun_dns_hijack'))) {
	config['tun']['dns-hijack'] = uci_array(uci.get('nikki-for-concord', 'mixin', 'tun_dns_hijacks'));
}

config['dns'] = {};
config['dns']['enable'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_enabled'));
config['dns']['cache-algorithm'] = uci.get('nikki-for-concord', 'mixin', 'dns_cache_algorithm');
config['dns']['listen'] = uci.get('nikki-for-concord', 'mixin', 'dns_listen');
config['dns']['ipv6'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_ipv6'));
config['dns']['enhanced-mode'] = uci.get('nikki-for-concord', 'mixin', 'dns_mode');
config['dns']['fake-ip-range'] = uci.get('nikki-for-concord', 'mixin', 'fake_ip_range');
config['dns']['fake-ip-range6'] = uci.get('nikki-for-concord', 'mixin', 'fake_ip6_range');
config['dns']['fake-ip-ttl'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'fake_ip_ttl'));
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'fake_ip_filter'))) {
	config['dns']['fake-ip-filter'] = uci_array(uci.get('nikki-for-concord', 'mixin', 'fake_ip_filters'));
}
config['dns']['fake-ip-filter-mode'] = uci.get('nikki-for-concord', 'mixin', 'fake_ip_filter_mode');

config['dns']['respect-rules'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_respect_rules'));
config['dns']['prefer-h3'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_doh_prefer_http3'));
config['dns']['use-system-hosts'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_system_hosts'));
config['dns']['use-hosts'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_hosts'));
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'hosts'))) {
	config['hosts'] = {};
	uci.foreach('nikki-for-concord', 'hosts', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		config['hosts'][section.domain_name] = uci_array(section.ip);
	});
}
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_nameserver'))) {
	config['dns']['default-nameserver'] = [];
	config['dns']['proxy-server-nameserver'] = [];
	config['dns']['direct-nameserver'] = [];
	config['dns']['nameserver'] = [];
	config['dns']['fallback'] = [];
	uci.foreach('nikki-for-concord', 'nameserver', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		push(config['dns'][section.type], ...uci_array(section.nameserver));
	})
}
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_proxy_server_nameserver_policy'))) {
	config['dns']['proxy-server-nameserver-policy'] = {};
	uci.foreach('nikki-for-concord', 'proxy_server_nameserver_policy', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		config['dns']['proxy-server-nameserver-policy'][section.matcher] = uci_array(section.nameserver);
	});
}
config['dns']['direct-nameserver-follow-policy'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_direct_nameserver_follow_policy'));
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'dns_nameserver_policy'))) {
	config['dns']['nameserver-policy'] = {};
	uci.foreach('nikki-for-concord', 'nameserver_policy', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		config['dns']['nameserver-policy'][section.matcher] = uci_array(section.nameserver);
	});
}

config['sniffer'] = {};
config['sniffer']['enable'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer'));
config['sniffer']['force-dns-mapping'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer_sniff_dns_mapping'));
config['sniffer']['parse-pure-ip'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer_sniff_pure_ip'));
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer_force_domain_name'))) {
	config['sniffer']['force-domain'] = uci_array(uci.get('nikki-for-concord', 'mixin', 'sniffer_force_domain_names'));
}
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer_ignore_domain_name'))) {
	config['sniffer']['skip-domain'] = uci_array(uci.get('nikki-for-concord', 'mixin', 'sniffer_ignore_domain_names'));
}
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'sniffer_sniff'))) {
	config['sniffer']['sniff'] = {};
	config['sniffer']['sniff']['HTTP'] = {};
	config['sniffer']['sniff']['TLS'] = {};
	config['sniffer']['sniff']['QUIC'] = {};
	uci.foreach('nikki-for-concord', 'sniff', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		config['sniffer']['sniff'][section.protocol]['port'] = uci_array(section.port);
		config['sniffer']['sniff'][section.protocol]['override-destination'] = uci_bool(section.overwrite_destination);
	});
}

config['mitm'] = {};
config['mitm']['enable'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'mitm_enable'));
const mitm_decrypt_tls = uci.get('nikki-for-concord', 'mixin', 'mitm_decrypt_tls');
config['mitm']['decrypt-tls'] = mitm_decrypt_tls == null ? true : uci_bool(mitm_decrypt_tls);
const mitm_auto_quic_block = uci.get('nikki-for-concord', 'mixin', 'mitm_auto_quic_block');
if (mitm_auto_quic_block != null) {
	config['mitm']['auto-quic-block'] = uci_bool(mitm_auto_quic_block);
}
const mitm_h2 = uci.get('nikki-for-concord', 'mixin', 'mitm_h2');
if (mitm_h2 != null) {
	config['mitm']['h2'] = uci_bool(mitm_h2);
}
const mitm_modules = [];
const mitm_module_paths = [];
uci.foreach('nikki-for-concord', 'mitm_module', (section) => {
	if (!section.path) {
		return;
	}
	if (index(mitm_module_paths, section.path) < 0) {
		push(mitm_module_paths, section.path);
	}
	if (!uci_bool(section.enabled) || !section.name) {
		return;
	}
	push(mitm_modules, {
		name: section.name,
		path: section.path,
		enabled: true,
	});
});

const mitm_module_state = '/etc/nikki-for-concord/mitm-module-paths';
const previous_paths = readfile(mitm_module_state);
if (previous_paths) {
	const mitm_core_home = uci.get('nikki-for-concord', 'config', 'core_home') || '/etc/nikki-for-concord/run';
	for (let path in split(previous_paths, '\n')) {
		if (path == '' || index(mitm_module_paths, path) >= 0 || substr(path, 0, 1) == '/' || index(path, '..') >= 0) {
			continue;
		}
		unlink(`${mitm_core_home}/mitm/${path}`);
	}
}
writefile(mitm_module_state, join('\n', mitm_module_paths));

if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'mitm_enable'))) {
	const mitm_lists = {
		mitm_hostnames: 'hostname',
		mitm_url_rewrite: 'url-rewrite',
		mitm_header_rewrite: 'header-rewrite',
		mitm_body_rewrite: 'body-rewrite',
		mitm_map_local: 'map-local',
		mitm_request_body_mock: 'request-body-mock',
		mitm_script: 'script',
	};
	for (let key in mitm_lists) {
		const values = uci_array(uci.get('nikki-for-concord', 'mixin', key));
		if (length(values) > 0) {
			config['mitm'][mitm_lists[key]] = values;
		}
	}
	if (length(mitm_modules) > 0) {
		config['mitm']['modules'] = mitm_modules;
	}
}

config['profile'] = {};
config['profile']['store-selected'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'selection_cache'));
config['profile']['store-fake-ip'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'fake_ip_cache'));

if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'rule_provider'))) {
	config['rule-providers'] = {};
	uci.foreach('nikki-for-concord', 'rule_provider', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		if (section.type == 'http') {
			config['rule-providers'][section.name] = {
				type: section.type,
				url: section.url,
				proxy: section.node,
				'size-limit': section.file_size_limit,
				format: section.file_format,
				behavior: section.behavior,
				interval: section.update_interval,
			}
		} else if (section.type == 'file') {
			config['rule-providers'][section.name] = {
				type: section.type,
				path: section.file_path,
				format: section.file_format,
				behavior: section.behavior,
			}
		}
	})
}
if (uci_bool(uci.get('nikki-for-concord', 'mixin', 'rule'))) {
	config['nikki-rules'] = [];
	uci.foreach('nikki-for-concord', 'rule', (section) => {
		if (!uci_bool(section.enabled)) {
			return;
		}
		const rule = [ section.type, section.matcher, section.node, uci_bool(section.no_resolve) ? 'no-resolve' : null ];
		push(config['nikki-rules'], join(',', filter(rule, (item) => item != null && item != '')));
	})
}

config['geox-url'] = {};
config['geox-url']['geosite'] = uci.get('nikki-for-concord', 'mixin', 'geosite_url');
config['geox-url']['mmdb'] = uci.get('nikki-for-concord', 'mixin', 'geoip_mmdb_url');
config['geox-url']['asn'] = uci.get('nikki-for-concord', 'mixin', 'geoip_asn_url');
config['geo-auto-update'] = uci_bool(uci.get('nikki-for-concord', 'mixin', 'geox_auto_update'));
config['geo-update-interval'] = uci_int(uci.get('nikki-for-concord', 'mixin', 'geox_update_interval'));

print(trim_all(config));
