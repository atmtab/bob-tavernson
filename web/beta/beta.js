// Бета-тест на странице игры: запись в тестеры, прогресс, отзывы.
// Подключается только в сборке для Cloudflare. Если сервер не отвечает, игра идёт как обычно.
{
const TOKEN = 'bob-beta-token', LATER = 'bob-beta-later';
const EVERY = 30; // секунд между отправками прогресса
const AWAY = 90; // секунд без нажатий, после которых время не считается

const store = {
	get(key) { try { return localStorage.getItem(key); } catch { return null; } },
	set(key, value) { try { value === null ? localStorage.removeItem(key) : localStorage.setItem(key, value); } catch { /* закрытое окно */ } },
};
const api = async (path, body) => {
	const answer = await fetch('/api/' + path, body && { method: 'POST', body: JSON.stringify(body) });
	const data = await answer.json();
	if (!answer.ok) throw Object.assign(new Error(data.error), { status: answer.status });
	return data;
};
const device = () => `${innerWidth}×${innerHeight}, ${navigator.userAgent}`;

let token = store.get(TOKEN), name = '';
let place = { chapter: null, title: '', scene: '', line: '' };
let steps = [], seconds = 0, touched = Date.now(), changed = false, sending = false;
let setPause = () => {};

// --- Прогресс ---

const send = async (last = false) => {
	if (!token || !changed || (sending && !last)) return;
	const body = { token, seconds, steps, device: device(), ...place };
	if (last) {
		// Страница закрывается: ответа уже не дождаться.
		if (navigator.sendBeacon('/api/progress', JSON.stringify(body))) { steps = []; seconds = 0; changed = false; }
		return;
	}
	sending = true;
	steps = []; seconds = 0; changed = false;
	try {
		await api('progress', body);
	} catch (e) {
		if (e.status === 404) signOut();
		else { steps = body.steps.concat(steps); seconds += body.seconds; changed = true; }
	}
	sending = false;
};

for (const kind of ['keydown', 'pointerdown', 'pointermove']) addEventListener(kind, () => { touched = Date.now(); }, true);
setInterval(() => {
	if (document.hidden || panel.open || place.chapter === null || Date.now() - touched > AWAY * 1000) return;
	seconds++;
	changed = true;
	if (seconds >= EVERY) send();
}, 1000);
document.addEventListener('visibilitychange', () => { if (document.hidden) send(true); });
addEventListener('pagehide', () => send(true));

// Сюда обращается игра: game/core/beta.gd.
window.bobBeta = {
	attach(onPause) { setPause = onPause; setPause(panel.open); },
	started(chapter, title) {
		place = { chapter, title, scene: '', line: '' };
		steps.push({ chapter, title });
		changed = true;
		tab.textContent = 'Отзыв';
		tab.classList.remove('ask');
		send();
	},
	finished() {
		steps.push({ chapter: place.chapter, title: place.title, finished: true });
		changed = true;
		tab.textContent = 'Как вам глава?';
		tab.classList.add('ask');
		send();
	},
	scene(scene, line) {
		place = { ...place, scene, line };
		changed = true;
	},
};

// --- Окно ---

document.head.insertAdjacentHTML('beforeend', '<link rel="stylesheet" href="beta.css">');
document.body.insertAdjacentHTML('beforeend', `
<button id="beta-tab" type="button" hidden>Отзыв</button>
<dialog id="beta" aria-labelledby="beta-title">
	<form id="beta-join" novalidate>
		<h2>Нужны бета-тестеры</h2>
		<p>Игра ещё в работе. Запишитесь, и мы увидим, где вы застряли и на какой сцене решили, что с вас хватит.</p>
		<label>Имя или ник <input name="name" maxlength="40" autocomplete="nickname" required></label>
		<label>Почта, если можно вам написать <input name="email" type="email" maxlength="120" autocomplete="email"></label>
		<p class="small">Сохраняются имя, почта, пройденные главы, место остановки, время в игре, отзывы, браузер и размер окна. Видит их только автор игры. Стереть всё можно в окне отзыва.</p>
		<p class="error" role="alert"></p>
		<div class="row"><button class="main">Записаться</button><button type="button" data-close>Играть без записи</button></div>
	</form>
	<form id="beta-feedback" novalidate>
		<h2>Книга отзывов</h2>
		<p class="where small"></p>
		<fieldset class="rating"><legend>Как вам?</legend>
			${['Критический провал', 'Провал', 'Ничья', 'Успех', 'Критический успех'].map((word, i) =>
				`<label title="${word}"><input type="radio" name="rating" value="${i + 1}" aria-label="${i + 1}: ${word}"><span>${i + 1}</span></label>`).join('')}
			<output></output>
		</fieldset>
		<fieldset class="kind"><legend>О чём речь</legend>
			${[['bug', 'Сломалось'], ['idea', 'Идея'], ['praise', 'Понравилось'], ['other', 'Другое']].map(([value, word]) =>
				`<label><input type="radio" name="kind" value="${value}"><span>${word}</span></label>`).join('')}
		</fieldset>
		<label>Что случилось или что поменять <textarea name="text" rows="5" maxlength="4000"></textarea></label>
		<p class="error" role="alert"></p>
		<div class="row"><button class="main">Отправить</button><button type="button" data-close>Вернуться в игру</button></div>
		<p class="who small"></p>
	</form>
	<div id="beta-thanks">
		<h2>Записано</h2>
		<p role="status"></p>
		<div class="row"><button type="button" class="main" data-close>В игру</button></div>
	</div>
</dialog>`);

const $ = (query) => document.querySelector(query);
const panel = $('#beta'), tab = $('#beta-tab'), join = $('#beta-join'), feedback = $('#beta-feedback'), thanks = $('#beta-thanks');

const show = (part) => {
	for (const other of [join, feedback, thanks]) other.hidden = other !== part;
	const title = part.querySelector('h2');
	panel.querySelector('#beta-title')?.removeAttribute('id');
	title.id = 'beta-title';
	part.querySelectorAll('.error').forEach((e) => { e.textContent = ''; });
	if (part === feedback) {
		$('#beta .where').textContent = place.chapter === null ? 'Отзыв об игре в целом.'
			: `К отзыву приложится место: ${place.title}${place.line ? `, «${place.line.length > 90 ? place.line.slice(0, 90).replace(/[\s.…]+$/, '') + '…' : place.line}»` : ''}`;
		who();
	}
	if (!panel.open) {
		panel.showModal();
		setPause(true);
	}
	panel.scrollTop = 0;
};
const say = (title, text) => {
	show(thanks);
	thanks.querySelector('h2').textContent = title;
	thanks.querySelector('p').textContent = text;
	thanks.querySelector('button').focus();
};
const link = (text, action) => {
	const b = document.createElement('button');
	b.type = 'button';
	b.className = 'link';
	b.textContent = text;
	b.addEventListener('click', action);
	return b;
};
const who = () => {
	const row = $('#beta .who');
	if (!token) return row.replaceChildren('Вы не записаны, отзыв уйдёт без имени. ', link('Записаться в тестеры', () => show(join)));
	const erase = link('Стереть мои данные', () => {
		row.replaceChildren('Стереть запись, прогресс и все ваши отзывы? ', link('Стереть', async () => {
			try {
				await api('forget', { token });
				signOut();
				store.set(LATER, '1');
				say('Стёрто', 'О вас здесь больше ничего не помнят. Играть можно и дальше.');
			} catch {
				feedback.querySelector('.error').textContent = 'Не получилось стереть. Попробуйте ещё раз.';
				who();
			}
		}), ' ', link('Оставить', who));
	});
	row.replaceChildren(name ? `Вы записаны как ${name}. ` : 'Вы записаны. ', erase);
};
const signOut = () => { token = null; name = ''; store.set(TOKEN, null); };

panel.addEventListener('close', () => {
	if (!token) store.set(LATER, '1');
	setPause(false);
	$('#canvas').focus();
});
panel.addEventListener('click', (e) => { if (e.target.closest('[data-close]')) panel.close(); });
// Игра слушает окно целиком, ей не нужно знать, что печатают в форме.
for (const kind of ['keydown', 'keyup', 'paste', 'mousedown', 'touchstart']) panel.addEventListener(kind, (e) => e.stopPropagation());
tab.addEventListener('click', () => show(feedback));
feedback.addEventListener('change', () => {
	const picked = feedback.querySelector('[name=rating]:checked');
	feedback.querySelector('output').textContent = picked ? picked.closest('label').title : '';
});

const onSubmit = (form, action) => form.addEventListener('submit', async (e) => {
	e.preventDefault();
	const button = form.querySelector('.main'), error = form.querySelector('.error');
	if (button.disabled) return;
	button.disabled = true;
	error.textContent = '';
	try {
		await action(Object.fromEntries(new FormData(form)));
	} catch (e) {
		error.textContent = e.status ? e.message : 'Нет связи с сервером. Текст на месте, попробуйте ещё раз.';
	}
	button.disabled = false;
});
onSubmit(join, async (form) => {
	const answer = await api('join', { ...form, device: device() });
	token = answer.token;
	name = answer.name;
	store.set(TOKEN, token);
	changed = true;
	send();
	say('Вы в отряде', `${name}, садитесь за любой стол. Кнопка «Отзыв» слева: жмите, как только что-то сломалось или рассмешило.`);
});
onSubmit(feedback, async (form) => {
	await api('feedback', { token, kind: form.kind, text: form.text, rating: Number(form.rating) || null, device: device(), ...place });
	feedback.reset();
	feedback.querySelector('output').textContent = '';
	tab.textContent = 'Отзыв';
	tab.classList.remove('ask');
	say('Записано', 'Спасибо. Бросок на убеждение не понадобился.');
});

// --- Начало ---

(async () => {
	try {
		if (token) name = (await api('me', { token })).name;
		else await api('beta');
	} catch (e) {
		if (!token || e.status !== 404) return; // сервера нет: ни кнопки, ни анкеты
		signOut();
	}
	tab.hidden = false;
	if (!token && !store.get(LATER)) show(join);
})();
}
