// Сервер бета-теста. Все данные лежат в одном Durable Object с базой SQLite.
import { DurableObject } from 'cloudflare:workers';

const MAX_BODY = 20000;
const MAX_TESTERS = 5000;
const MAX_FEEDBACK = 20000;
const KINDS = ['bug', 'idea', 'praise', 'other'];

const sha256 = async (text) => {
	const hash = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
	return [...new Uint8Array(hash)].map((b) => b.toString(16).padStart(2, '0')).join('');
};
const reply = (status, body) => Response.json(body, { status, headers: { 'Cache-Control': 'no-store' } });
const line = (value, max) => (typeof value === 'string' ? value.replace(/\s+/g, ' ').trim().slice(0, max) : '');
const whole = (value, min, max) => (Number.isInteger(value) && value >= min && value <= max ? value : null);

export default {
	async fetch(request, env) {
		const url = new URL(request.url);
		const path = url.pathname;
		const origin = request.headers.get('Origin');
		if (origin && origin !== url.origin) return reply(403, { error: 'Чужой сайт' });
		const beta = env.BETA.get(env.BETA.idFromName('beta'));

		if (path === '/api/beta' && request.method === 'GET') return reply(200, { ok: true });

		let body = {};
		if (request.method === 'POST') {
			const text = await request.text();
			if (text.length > MAX_BODY) return reply(413, { error: 'Слишком длинное сообщение' });
			try {
				body = JSON.parse(text);
			} catch {
				body = null;
			}
			if (body === null || typeof body !== 'object') return reply(400, { error: 'Не разобрать запрос' });
		}

		if (path.startsWith('/api/admin/')) {
			const key = (request.headers.get('Authorization') || '').replace(/^Bearer /, '');
			if (!key || (await sha256(key)) !== env.ADMIN_KEY_SHA256) return reply(401, { error: 'Нужен ключ' });
			if (path === '/api/admin/data' && request.method === 'GET') return reply(200, await beta.report());
			if (path === '/api/admin/done' && request.method === 'POST') return reply(200, await beta.markDone(body.id, body.done === true));
			if (path === '/api/admin/forget' && request.method === 'POST') return reply(200, await beta.forget(whole(body.id, 1, 1e9)));
			return reply(404, { error: 'Нет такого адреса' });
		}

		const action = { '/api/join': 'join', '/api/me': 'me', '/api/progress': 'progress', '/api/feedback': 'feedback', '/api/forget': 'forgetMe' }[path];
		if (!action || request.method !== 'POST') return reply(404, { error: 'Нет такого адреса' });
		const token = typeof body.token === 'string' && body.token ? await sha256(body.token) : '';
		const [status, answer] = await beta[action](body, token, request.headers.get('CF-Connecting-IP') || '');
		return reply(status, answer);
	},
};

export class Beta extends DurableObject {
	// Счётчики по адресам живут только в памяти: адреса не сохраняются.
	recent = new Map();

	constructor(ctx, env) {
		super(ctx, env);
		this.sql = ctx.storage.sql;
		this.sql.exec(`
			CREATE TABLE IF NOT EXISTS testers (
				id INTEGER PRIMARY KEY, token TEXT NOT NULL UNIQUE, name TEXT NOT NULL, email TEXT NOT NULL,
				created INTEGER NOT NULL, seen INTEGER NOT NULL, seconds INTEGER NOT NULL DEFAULT 0,
				chapter INTEGER, title TEXT NOT NULL DEFAULT '', scene TEXT NOT NULL DEFAULT '',
				line TEXT NOT NULL DEFAULT '', device TEXT NOT NULL DEFAULT '');
			CREATE TABLE IF NOT EXISTS chapters (
				tester INTEGER NOT NULL, chapter INTEGER NOT NULL, title TEXT NOT NULL,
				started INTEGER NOT NULL, finished INTEGER, PRIMARY KEY (tester, chapter)) WITHOUT ROWID;
			CREATE TABLE IF NOT EXISTS feedback (
				id INTEGER PRIMARY KEY, tester INTEGER, kind TEXT NOT NULL, rating INTEGER, text TEXT NOT NULL,
				chapter INTEGER, title TEXT NOT NULL, scene TEXT NOT NULL, line TEXT NOT NULL,
				device TEXT NOT NULL, created INTEGER NOT NULL, done INTEGER NOT NULL DEFAULT 0);
		`);
	}

	/** Не чаще limit раз в час с одного адреса. */
	tooOften(what, ip, limit) {
		const now = Date.now();
		if (this.recent.size > 5000) this.recent.clear();
		const key = `${what} ${ip}`;
		const times = (this.recent.get(key) || []).filter((t) => now - t < 3600e3);
		if (times.length >= limit) return true;
		times.push(now);
		this.recent.set(key, times);
		return false;
	}

	count(table) {
		return this.sql.exec(`SELECT COUNT(*) AS n FROM ${table}`).one().n;
	}

	who(token) {
		return token ? this.sql.exec('SELECT * FROM testers WHERE token = ?', token).toArray()[0] : undefined;
	}

	async join(body, _token, ip) {
		const name = line(body.name, 40);
		const email = line(body.email, 120);
		if (!name) return [400, { error: 'Напишите имя или ник' }];
		if (email && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return [400, { error: 'В почте опечатка' }];
		if (this.tooOften('join', ip, 10)) return [429, { error: 'Слишком много записей подряд. Попробуйте через час' }];
		if (this.count('testers') >= MAX_TESTERS) return [503, { error: 'Набор в тест закрыт: все места заняты' }];
		const token = crypto.randomUUID() + crypto.randomUUID();
		const hash = await sha256(token);
		const now = Date.now();
		this.sql.exec('INSERT INTO testers (token, name, email, created, seen, device) VALUES (?, ?, ?, ?, ?, ?)',
			hash, name, email, now, now, line(body.device, 250));
		return [200, { token, name }];
	}

	me(_body, token) {
		const tester = this.who(token);
		return tester ? [200, { name: tester.name }] : [404, { error: 'Нет такого тестера' }];
	}

	progress(body, token) {
		const tester = this.who(token);
		if (!tester) return [404, { error: 'Нет такого тестера' }];
		const now = Date.now();
		const chapter = whole(body.chapter, 0, 99);
		if (chapter === null) {
			this.sql.exec('UPDATE testers SET seen = ? WHERE id = ?', now, tester.id);
		} else {
			this.sql.exec('UPDATE testers SET seen = ?, seconds = seconds + ?, chapter = ?, title = ?, scene = ?, line = ?, device = ? WHERE id = ?',
				now, whole(body.seconds, 0, 3600) ?? 0, chapter, line(body.title, 80), line(body.scene, 60), line(body.line, 200),
				line(body.device, 250), tester.id);
		}
		for (const step of Array.isArray(body.steps) ? body.steps.slice(0, 40) : []) {
			const number = whole(step?.chapter, 0, 99);
			if (number === null) continue;
			this.sql.exec('INSERT INTO chapters (tester, chapter, title, started) VALUES (?, ?, ?, ?) ON CONFLICT DO NOTHING',
				tester.id, number, line(step.title, 80), now);
			if (step.finished === true) {
				this.sql.exec('UPDATE chapters SET finished = ? WHERE tester = ? AND chapter = ? AND finished IS NULL', now, tester.id, number);
			}
		}
		return [200, { ok: true }];
	}

	feedback(body, token, ip) {
		const text = typeof body.text === 'string' ? body.text.trim().slice(0, 4000) : '';
		const rating = whole(body.rating, 1, 5);
		if (!text && !rating) return [400, { error: 'Поставьте оценку или напишите пару слов' }];
		if (this.tooOften('feedback', ip, 40)) return [429, { error: 'Слишком много отзывов подряд. Попробуйте через час' }];
		if (this.count('feedback') >= MAX_FEEDBACK) return [503, { error: 'Книга отзывов заполнена' }];
		this.sql.exec(`INSERT INTO feedback (tester, kind, rating, text, chapter, title, scene, line, device, created)
			VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
			this.who(token)?.id ?? null, KINDS.includes(body.kind) ? body.kind : 'other', rating, text,
			whole(body.chapter, 0, 99), line(body.title, 80), line(body.scene, 60), line(body.line, 200),
			line(body.device, 250), Date.now());
		return [200, { ok: true }];
	}

	forgetMe(_body, token) {
		const tester = this.who(token);
		if (tester) this.forget(tester.id);
		return [200, { ok: true }];
	}

	// --- Для страницы /beta ---

	report() {
		return {
			now: Date.now(),
			testers: this.sql.exec(`SELECT id, name, email, created, seen, seconds, chapter, title, scene, line, device
				FROM testers ORDER BY seen DESC`).toArray(),
			chapters: this.sql.exec('SELECT * FROM chapters ORDER BY chapter').toArray(),
			feedback: this.sql.exec('SELECT * FROM feedback ORDER BY id DESC').toArray(),
		};
	}

	markDone(id, done) {
		this.sql.exec('UPDATE feedback SET done = ? WHERE id = ?', done ? 1 : 0, whole(id, 1, 1e9));
		return { ok: true };
	}

	/** Стереть тестера вместе с прогрессом и отзывами. */
	forget(id) {
		this.ctx.storage.transactionSync(() => {
			this.sql.exec('DELETE FROM feedback WHERE tester = ?', id);
			this.sql.exec('DELETE FROM chapters WHERE tester = ?', id);
			this.sql.exec('DELETE FROM testers WHERE id = ?', id);
		});
		return { ok: true };
	}
}
