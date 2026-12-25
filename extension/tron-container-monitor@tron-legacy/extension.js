// SPDX-License-Identifier: GPL-2.0-or-later
import Clutter from 'gi://Clutter';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import St from 'gi://St';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';

const REFRESH_OPEN = 5;     // seconds, while the menu is open
const REFRESH_IDLE = 60;    // seconds, otherwise
const BAR_WIDTH = 240;
const WARNING = 60;         // percent
const CRITICAL = 85;

function percent(text) {
    const value = Number.parseFloat(text);
    return Number.isFinite(value) ? value : 0;
}

function level(value) {
    if (value >= CRITICAL)
        return 'tron-critical';
    return value >= WARNING ? 'tron-warning' : 'tron-normal';
}

async function readStats(cancellable) {
    const proc = Gio.Subprocess.new(
        ['podman', 'stats', '--no-stream', '--format', 'json'],
        Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_PIPE);

    const [stdout, stderr] = await new Promise((resolve, reject) => {
        proc.communicate_utf8_async(null, cancellable, (source, result) => {
            try {
                const [, out, err] = source.communicate_utf8_finish(result);
                resolve([out, err]);
            } catch (e) {
                // Don't leave podman running after the extension was disabled
                source.force_exit();
                reject(e);
            }
        });
    });

    if (!proc.get_successful())
        throw new Error(stderr.trim().split('\n').pop() || 'podman failed');
    return JSON.parse(stdout.trim() || '[]');
}

const ContainerItem = GObject.registerClass(
class ContainerItem extends PopupMenu.PopupBaseMenuItem {
    constructor(container) {
        super({reactive: false});
        const box = new St.BoxLayout({
            style_class: 'tron-container',
            orientation: Clutter.Orientation.VERTICAL,
        });
        this.add_child(box);
        box.add_child(new St.Label({
            text: container.name ?? container.id ?? '?',
            style_class: 'tron-name',
        }));
        this._addBar(box, 'CPU', percent(container.cpu_percent), container.cpu_percent);
        this._addBar(box, 'RAM', percent(container.mem_percent), container.mem_usage);
    }

    _addBar(parent, label, value, text) {
        const row = new St.BoxLayout();
        row.add_child(new St.Label({text: label, style_class: 'tron-label'}));
        row.add_child(new St.Label({
            text: text ?? '',
            style_class: `tron-value ${level(value)}`,
            x_expand: true,
            x_align: Clutter.ActorAlign.END,
        }));
        parent.add_child(row);

        const trough = new St.Widget({style_class: 'tron-trough', width: BAR_WIDTH});
        // CPU can exceed 100 % on multi-core machines
        const width = Math.round(BAR_WIDTH * Math.min(value, 100) / 100);
        trough.add_child(new St.Widget({
            style_class: `tron-bar ${level(value)}`,
            width,
            visible: width > 0,
        }));
        parent.add_child(trough);
    }
});

const Indicator = GObject.registerClass(
class Indicator extends PanelMenu.Button {
    constructor(path) {
        super(0.5, 'Tron Container Monitor');

        const box = new St.BoxLayout({style_class: 'panel-status-menu-box'});
        box.add_child(new St.Icon({
            gicon: Gio.icon_new_for_string(`${path}/container-symbolic.svg`),
            style_class: 'system-status-icon',
        }));
        this._count = new St.Label({text: '–', y_align: Clutter.ActorAlign.CENTER});
        box.add_child(this._count);
        this.add_child(box);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem('CONTAINERS'));
        // Scrolls when there are more containers than fit on the screen
        this._section = new PopupMenu.PopupMenuSection();
        const scroll = new St.ScrollView({
            style_class: 'tron-scroll',
            child: this._section.actor,
        });
        const wrapper = new PopupMenu.PopupMenuSection();
        wrapper.actor.add_child(scroll);
        this.menu.addMenuItem(wrapper);

        this._cancellable = new Gio.Cancellable();
        this._timeoutId = 0;
        this._busy = false;
        this.menu.connectObject('open-state-changed', () => this._refresh(), this);
        this._refresh();
    }

    _schedule() {
        this._unschedule();
        this._timeoutId = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT,
            this.menu.isOpen ? REFRESH_OPEN : REFRESH_IDLE, () => {
                this._timeoutId = 0;
                this._refresh();
                return GLib.SOURCE_REMOVE;
            });
    }

    _unschedule() {
        if (this._timeoutId)
            GLib.source_remove(this._timeoutId);
        this._timeoutId = 0;
    }

    async _refresh() {
        if (this._busy)
            return;
        this._busy = true;
        this._unschedule();

        const cancellable = this._cancellable;
        let containers = [];
        let message = 'No running containers';
        try {
            containers = await readStats(cancellable);
        } catch (e) {
            message = e.matches?.(GLib.SpawnError, GLib.SpawnError.NOENT)
                ? 'podman not found' : e.message;
        }
        // The indicator is gone if it was destroyed while podman was running
        if (cancellable.is_cancelled())
            return;

        this._busy = false;
        this._show(containers, message);
        this._schedule();
    }

    _show(containers, message) {
        this._count.text = `${containers.length}`;
        this._section.removeAll();
        containers.sort((a, b) => percent(b.cpu_percent) - percent(a.cpu_percent));
        for (const container of containers)
            this._section.addMenuItem(new ContainerItem(container));
        if (containers.length === 0)
            this._section.addMenuItem(new PopupMenu.PopupMenuItem(message, {reactive: false}));
    }

    destroy() {
        this._cancellable.cancel();
        this._unschedule();
        this.menu.disconnectObject(this);
        super.destroy();
    }
});

export default class TronContainerMonitor extends Extension {
    enable() {
        this._indicator = new Indicator(this.path);
        Main.panel.addToStatusArea(this.uuid, this._indicator);
    }

    disable() {
        this._indicator?.destroy();
        this._indicator = null;
    }
}
