"use strict";

const host = "com.drownin.playlist";
const playlistPath = /^\/playlist\/[a-zA-Z0-9]+\/?$/;
let connection;
let playbackTabId;

function playlist(tab) {
    if (!tab?.url) return null;
    const url = new URL(tab.url);
    return url.origin === "https://open.spotify.com" && playlistPath.test(url.pathname)
        ? url.pathname.replace(/\/$/, "") : null;
}

async function handle(request) {
    const isPlaylist = ["list", "play"].includes(request?.action);
    if (!isPlaylist && !["status", "control", "seek"].includes(request?.action)) throw new Error("Unknown Spotify command.");
    const tabs = (await chrome.tabs.query({url: "https://open.spotify.com/*"}))
        .filter(tab => tab.url && new URL(tab.url).origin === "https://open.spotify.com")
        .sort((a, b) => (b.lastAccessed ?? 0) - (a.lastAccessed ?? 0));
    const tab = isPlaylist
        ? request.tabId == null ? tabs.find(playlist) : tabs.find(candidate => candidate.id === request.tabId)
        : tabs.find(candidate => candidate.id === playbackTabId) ?? tabs.find(candidate => candidate.audible) ?? tabs[0];
    const path = playlist(tab);
    if (isPlaylist && (!path || (request.path && request.path !== path))) {
        throw new Error("Open the playlist in Spotify Web, then refresh the list.");
    }
    if (!tab) return {player: null};
    let reply;
    try {
        reply = await chrome.tabs.sendMessage(tab.id, {...request, path});
        if (isPlaylist && reply?.needsVisible) {
            await chrome.tabs.update(tab.id, {active: true});
            reply = await chrome.tabs.sendMessage(tab.id, {...request, path});
            if (reply?.needsVisible) return {error: "Restore the Brave window, then click Load more again."};
        }
    } catch {
        throw new Error("Reload the Spotify tab once to connect Drownin, then try again.");
    }
    if (request.action === "play" && reply?.ok) playbackTabId = tab.id;
    return {...reply, tabId: tab.id, path};
}

function connect() {
    if (connection) return;
    const port = chrome.runtime.connectNative(host);
    connection = port;
    port.onMessage.addListener(async request => {
        try {
            const reply = await handle(request);
            if (connection === port) port.postMessage(reply);
        } catch (error) {
            if (connection === port) port.postMessage({error: error.message});
        }
    });
    port.onDisconnect.addListener(() => {
        void chrome.runtime.lastError;
        if (connection === port) {
            connection = null;
            setTimeout(connect, 3000);
        }
    });
}

chrome.runtime.onStartup.addListener(connect);
chrome.runtime.onInstalled.addListener(connect);
connect();
