"use strict";

(() => {
    const gridSelector = '[data-testid="playlist-tracklist"]';
    const trackSelector = '[data-testid="tracklist-row"]';
    const nap = ms => new Promise(resolve => setTimeout(resolve, ms));
    const controls = {
        Previous: "control-button-skip-back",
        Toggle: "control-button-playpause",
        Next: "control-button-skip-forward"
    };
    const control = name => document.querySelector('[data-testid="' + controls[name] + '"]');
    const isEnabled = button => Boolean(button && !button.disabled && button.getAttribute("aria-disabled") !== "true");
    const playing = button => /paus/i.test(button?.getAttribute("aria-label") || "");
    const seekInput = () => document.querySelector('[data-testid="playback-progressbar"] input[type="range"]');

    function seconds(value) {
        if (!/^\d+(?::\d{1,2})+$/.test(value ?? "")) return null;
        return value.split(":").reduce((sum, part) => sum * 60 + Number(part), 0);
    }

    function readPlayer() {
        const bar = document.querySelector('[data-testid="now-playing-bar"]');
        const widget = bar?.querySelector('[data-testid="now-playing-widget-v2"], [data-testid="now-playing-widget"]');
        const title = widget?.querySelector('[data-testid="context-item-link"], a[href*="/track/"], a[href*="/episode/"]')
            ?.textContent.trim();
        if (!title) return null;
        const toggle = control("Toggle");
        return {
            title,
            artist: [...widget.querySelectorAll('a[href*="/artist/"], a[href*="/show/"]')]
                .map(link => link.textContent.trim()).join(", "),
            cover: widget.querySelector("img")?.currentSrc || null,
            position: seconds(bar.querySelector('[data-testid="playback-position"]')?.textContent.trim()),
            duration: seconds(bar.querySelector('[data-testid="playback-duration"]')?.textContent.trim()),
            playing: playing(toggle),
            canToggle: isEnabled(toggle),
            canPrevious: isEnabled(control("Previous")),
            canNext: isEnabled(control("Next")),
            canSeek: isEnabled(seekInput()) && Number(seekInput()?.max) > 0
        };
    }

    async function seek(request) {
        const player = readPlayer();
        const input = seekInput();
        if (!player?.canSeek || !input || !Number.isFinite(request.seconds)) throw new Error("Seeking is unavailable in Spotify.");
        if (player.title !== request.title || player.artist !== request.artist) {
            throw new Error("The track changed before seeking.");
        }
        const target = Math.max(0, Math.min(Number(input.max), request.seconds * 1000));
        const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set;
        setter.call(input, target);
        input.dispatchEvent(new Event("input", {bubbles: true}));
        input.dispatchEvent(new Event("change", {bubbles: true}));
        const tolerance = Math.max(2, Number(input.step) / 2000 + 1);
        for (let attempt = 0; attempt < 15; attempt++) {
            await nap(100);
            const current = readPlayer();
            if (current?.title !== request.title || current.artist !== request.artist) break;
            if (current.position != null && Math.abs(current.position - target / 1000) <= tolerance) {
                return {player: current};
            }
        }
        throw new Error("Spotify did not confirm the new playback position.");
    }

    async function playerCommand(request) {
        if (request.action === "seek") return seek(request);
        if (request.action === "control") {
            if (!Object.hasOwn(controls, request.command)) throw new Error("Invalid playback command.");
            const button = control(request.command);
            if (!isEnabled(button)) throw new Error("This control is unavailable in Spotify.");
            button.click();
            await nap(180);
        }
        return {player: readPlayer()};
    }

    function assertPage(path) {
        if (location.pathname.replace(/\/$/, "") !== path) {
            throw new Error("The Spotify playlist changed. Refresh the list.");
        }
    }

    function readRows(grid) {
        return Array.from(grid.querySelectorAll(trackSelector), row => {
            const index = Number(row.closest("[aria-rowindex]")?.getAttribute("aria-rowindex")) - 2;
            const link = row.querySelector('a[href*="/track/"], a[href*="/episode/"]');
            return {
                row, index, id: link?.getAttribute("href"), title: link?.textContent.trim(),
                artist: [...row.querySelectorAll('a[href*="/artist/"], a[href*="/show/"]')]
                    .map(a => a.textContent.trim()).join(", ")
            };
        }).filter(track => Number.isInteger(track.index) && track.index >= 0 && track.id && track.title);
    }

    function viewport(grid) {
        const spotifyViewport = grid.closest("[data-overlayscrollbars-viewport]");
        if (spotifyViewport && spotifyViewport.scrollHeight > spotifyViewport.clientHeight) return spotifyViewport;
        for (let node = grid.parentElement; node; node = node.parentElement) {
            if (node.scrollHeight > node.clientHeight && /auto|scroll/.test(getComputedStyle(node).overflowY)) return node;
        }
        return document.scrollingElement;
    }

    async function atRow(grid, scroll, index, path) {
        const visible = () => readRows(grid);
        let rows = visible();
        if (rows.some(row => row.index === index)) return rows;
        const rowHeight = parseFloat(getComputedStyle(grid).getPropertyValue("--row-height")) || 56;
        for (const fraction of [0.33, 0.08, 0.68]) {
            const anchor = rows[0];
            const listOffset = anchor
                ? anchor.row.getBoundingClientRect().top - anchor.index * rowHeight
                : grid.getBoundingClientRect().top + rowHeight;
            const target = scroll.scrollTop + listOffset - scroll.getBoundingClientRect().top +
                index * rowHeight - scroll.clientHeight * fraction;
            scroll.scrollTo({top: target, behavior: "instant"});
            // The virtual list listens on this viewport and can miss a throttled scroll notification.
            scroll.dispatchEvent(new Event("scroll"));
            const deadline = performance.now() + 1150;
            do {
                await nap(90);
                assertPage(path);
                rows = visible();
                if (rows.some(row => row.index === index)) return rows;
                if (document.hidden) return rows;
            } while (performance.now() < deadline);
        }
        return rows;
    }

    async function getPlaylist(request) {
        assertPage(request.path);
        let grid = document.querySelector(gridSelector);
        for (let n = 0; !grid && n < 10; n++) {
            await nap(150);
            assertPage(request.path);
            grid = document.querySelector(gridSelector);
        }
        if (!grid) {
            if (document.querySelector('[data-testid="playlist-page"]')) {
                return {title: document.querySelector("main h1")?.textContent.trim() || "Playlist", total: 0, tracks: []};
            }
            throw new Error("Spotify has not loaded the playlist. Open it in Brave and try again.");
        }
        const scroll = viewport(grid);
        const originalTop = scroll.scrollTop;
        try {
            if (request.action === "play") {
                if (!Number.isInteger(request.index) || request.index < 0 || typeof request.id !== "string") {
                    throw new Error("Invalid track selection.");
                }
                const rows = await atRow(grid, scroll, request.index, request.path);
                const match = rows.find(row => row.index === request.index && row.id === request.id);
                if (!match && document.hidden) return {needsVisible: true};
                if (!match) throw new Error("The playlist changed. Refresh the list before playing this track.");
                // Spotify puts the row's play/pause button in the first grid cell.
                const button = match.row.querySelector('[aria-colindex="1"] button');
                if (!button || button.disabled) throw new Error("Spotify cannot play this track right now.");
                const selected = () => playing(button) || (() => {
                    const player = readPlayer();
                    return player?.playing && player.title === match.title && player.artist === match.artist;
                })();
                if (!selected()) {
                    button.click();
                    for (let attempt = 0; attempt < 15 && !selected(); attempt++) {
                        await nap(140);
                        assertPage(request.path);
                    }
                    if (!selected()) throw new Error("Spotify did not confirm playback. Check the browser player.");
                }
                return {ok: true, title: match.title, player: readPlayer()};
            }
            const title = grid.getAttribute("aria-label")?.trim() || document.querySelector("main h1")?.textContent.trim() || "Playlist";
            const total = Math.max(0, Number(grid.getAttribute("aria-rowcount")) - 1);
            const start = Math.max(0, Number.isInteger(request.start) ? request.start : 0);
            const stop = Math.min(total, start + 100);
            const tracks = new Map();
            let next = start;
            while (next < stop) {
                const rows = await atRow(grid, scroll, next, request.path);
                for (const {row, ...track} of rows) {
                    if (track.index >= start && track.index < stop) tracks.set(track.index, track);
                }
                if (!tracks.has(next)) {
                    if (document.hidden) return {needsVisible: true};
                    if (!tracks.size) throw new Error("Spotify could not load these tracks. Try refreshing the playlist.");
                    break;
                }
                while (next < stop && tracks.has(next)) next++;
            }
            return {title, total, next, tracks: [...tracks.values()]
                .filter(track => track.index < next).sort((a, b) => a.index - b.index)};
        } finally {
            if (location.pathname.replace(/\/$/, "") === request.path && scroll.scrollTop !== originalTop) {
                scroll.scrollTo({top: originalTop, behavior: "instant"});
            }
        }
    }

    chrome.runtime.onMessage.addListener((request, sender, respond) => {
        if (sender.id !== chrome.runtime.id || !["list", "play", "status", "control", "seek"].includes(request?.action)) return;
        const operation = ["status", "control", "seek"].includes(request.action) ? playerCommand(request) : getPlaylist(request);
        operation.then(respond, error => respond({error: error.message}));
        return true;
    });
})();
