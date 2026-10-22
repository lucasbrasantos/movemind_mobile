(() => {
  'use strict';
  const { references, sources, date } = window.NUTRITION_RESEARCH;
  const byId = new Map(references.map(ref => [ref.id, ref]));
  const stageNames = { registrar: 'Registrar', analise: 'Análise / espera', revisao: 'Revisão', resolver: 'Resolver item', detalhe: 'Visualização' };
  const $ = id => document.getElementById(id);
  const escape = value => String(value).replace(/[&<>"']/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[char]));
  const key = 'movemind.nutrition-research.v1';
  let favorites = new Set();
  let comparison = [];
  let theme = 'dark';
  let storageAvailable = true;
  let lastTrigger;
  let toastTimer;
  try {
    const stored = JSON.parse(localStorage.getItem(key) || '{}');
    if (!stored || typeof stored !== 'object' || (stored.favorites !== undefined && !Array.isArray(stored.favorites))) throw new Error('invalid preferences');
    favorites = new Set((stored.favorites || []).filter(id => byId.has(id)));
    theme = stored.theme === 'light' ? 'light' : 'dark';
  } catch {
    storageAvailable = false;
    $('storage-note').textContent = 'Não foi possível ler preferências locais. Exporte suas escolhas antes de fechar.';
  }
  const star = '<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="1.7"><path d="m12 3 2.8 5.7 6.3.9-4.5 4.4 1.1 6.2L12 17.3l-5.7 2.9 1.1-6.2L3 9.6l6.2-.9Z"/></svg>';
  function announce(message) {
    clearTimeout(toastTimer);
    $('announcement').textContent = message;
    $('announcement').classList.add('visible');
    toastTimer = setTimeout(() => $('announcement').classList.remove('visible'), 4200);
  }
  function persist() {
    try {
      localStorage.setItem(key, JSON.stringify({ favorites: [...favorites], theme }));
      storageAvailable = true;
      $('storage-note').textContent = 'Suas escolhas ficam neste navegador. Exporte para compartilhar.';
    } catch {
      storageAvailable = false;
      $('storage-note').textContent = 'Armazenamento indisponível: escolhas só nesta sessão. Use Exportar favoritas.';
    }
  }
  function applyTheme() {
    document.documentElement.dataset.theme = theme;
    $('theme').textContent = theme === 'dark' ? 'Tema claro' : 'Tema escuro';
    $('theme').setAttribute('aria-pressed', String(theme === 'light'));
    document.querySelector('.brand img').src = `../../../assets/brand/logo-horizontal-${theme}.png`;
  }
  function tags(ref) {
    return `<div class="tags">${ref.stages.map(s => `<span class="tag">${stageNames[s]}</span>`).join('')}${ref.analogy ? '<span class="tag warn">Analogia · outro fluxo</span>' : ''}${ref.app === 'MoveMind' ? '<span class="tag">Protótipo local</span>' : ''}</div>`;
  }
  function actionButtons(ref) {
    const chosen = favorites.has(ref.id);
    return `<div class="card-actions"><button type="button" data-favorite="${ref.id}" aria-label="${chosen ? 'Remover favorita' : 'Favoritar'} ${ref.id}" aria-pressed="${chosen}">${star}${chosen ? 'Favorita' : 'Favoritar'}</button><button type="button" data-compare="${ref.id}" aria-label="Comparar ${ref.id}" aria-pressed="${comparison.includes(ref.id)}">${comparison.includes(ref.id) ? 'Selecionada' : 'Comparar'}</button></div>`;
  }
  function imageMarkup(ref, lazy = false) {
    return `<img src="${escape(ref.image)}" alt="${escape(`${ref.app}: ${ref.title}. ${ref.observed}`)}" ${lazy ? 'loading="lazy"' : ''} decoding="async">`;
  }
  function renderGrid() {
    const stage = $('stage').value, app = $('app').value, selection = $('selection').value;
    const visible = references.filter(ref => (stage === 'all' || ref.stages.includes(stage)) && (app === 'all' || ref.app === app) &&
      (selection === 'all' || (selection === 'recommended' && ref.recommended) || (selection === 'favorites' && favorites.has(ref.id)) || (selection === 'movemind' && ref.app === 'MoveMind')));
    $('grid').innerHTML = visible.map(ref => `<article class="card" id="card-${ref.id}"><button type="button" class="card-image" data-open="${ref.id}" aria-label="Ampliar ${ref.id}: ${escape(ref.title)}">${imageMarkup(ref, true)}<span class="image-hint" aria-hidden="true">Ampliar ↗</span></button><div class="card-body"><div class="card-meta"><span class="ref-id">${ref.id}</span><span>${escape(ref.app)}</span></div><h3>${escape(ref.title)}</h3>${tags(ref)}<p class="card-description">${escape(ref.adopt)}</p>${actionButtons(ref)}<button type="button" class="card-more quiet" data-open="${ref.id}">Ver análise e fonte</button></div></article>`).join('');
    $('count').textContent = `${visible.length} de ${references.length} referências · 16 externas + 5 MoveMind`;
    $('empty').hidden = visible.length > 0;
    updateDock();
  }
  function updateDock() {
    $('favorite-count').textContent = `${favorites.size} favorita${favorites.size === 1 ? '' : 's'}`;
    $('compare-count').textContent = comparison.length ? `${comparison.join(' + ')} · ${comparison.length}/2` : '0 de 2 para comparar';
    $('compare').disabled = comparison.length !== 2;
    $('clear-compare').disabled = comparison.length === 0;
    $('export').disabled = favorites.size === 0;
    document.querySelectorAll('[data-favorite]').forEach(button => {
      const id = button.dataset.favorite, chosen = favorites.has(id);
      button.setAttribute('aria-pressed', String(chosen));
      button.setAttribute('aria-label', `${chosen ? 'Remover favorita' : 'Favoritar'} ${id}`);
      button.innerHTML = `${star}${chosen ? 'Favorita' : 'Favoritar'}`;
    });
    document.querySelectorAll('[data-compare]').forEach(button => {
      const selected = comparison.includes(button.dataset.compare);
      button.setAttribute('aria-pressed', String(selected));
      button.textContent = selected ? 'Selecionada' : 'Comparar';
    });
  }
  function sourceLinks(ref) {
    return [ref.source, ...(ref.related || [])].map(id => {
      const source = sources[id];
      return `<a href="${escape(source.url)}" target="_blank" rel="noopener noreferrer">${escape(source.title)} ↗</a>`;
    }).join('');
  }
  function notes(ref) {
    const fields = [['Observado na imagem', ref.observed], ['O que facilita · avaliação', ref.benefit], ['O que pode dificultar · avaliação', ref.friction], ['O que aproveitar · proposta', ref.adopt], ['Adaptação ao contrato MoveMind', ref.adapt], ['Limites da evidência', ref.limit]];
    return `<div class="viewer-notes">${tags(ref)}<p class="viewer-meta">${escape(ref.platform)}<br>${escape(sources[ref.source].kind)} · consulta ${date}</p><dl>${fields.map(([label, value]) => `<dt>${escape(label)}</dt><dd>${escape(value)}</dd>`).join('')}</dl><div class="source-links">${sourceLinks(ref)}</div>${actionButtons(ref)}</div>`;
  }
  function figure(ref) {
    return `<figure class="viewer-figure">${imageMarkup(ref)}<button class="zoom-control" type="button" data-zoom aria-pressed="false">Ler em tamanho maior</button><figcaption>${ref.id} · ${escape(sources[ref.source].kind)}. Proporções e conteúdo preservados. Crédito: ${escape(ref.app)}.</figcaption></figure>`;
  }
  function showDialog(title, content, trigger) {
    if (!$('viewer').open) lastTrigger = trigger || document.activeElement;
    $('viewer-title').textContent = title;
    $('viewer-content').innerHTML = content;
    if (!$('viewer').open) $('viewer').showModal();
    $('viewer').scrollTop = 0;
    $('close-viewer').focus();
  }
  function openReference(id, trigger) {
    const ref = byId.get(id);
    if (ref) showDialog(`${ref.id} · ${ref.app}`, `<div class="viewer-single">${figure(ref)}${notes(ref)}</div>`, trigger);
  }
  document.addEventListener('click', event => {
    const button = event.target.closest('button');
    if (!button) return;
    if (button.dataset.open) openReference(button.dataset.open, button);
    if (button.dataset.favorite) {
      const id = button.dataset.favorite;
      if (favorites.has(id)) favorites.delete(id); else favorites.add(id);
      persist();
      if ($('selection').value === 'favorites') {
        const inViewer = $('viewer').open;
        renderGrid();
        if (!inViewer) ($('grid').querySelector('[data-favorite]') || $('show-all')).focus();
      }
      updateDock();
      announce(`${id} ${favorites.has(id) ? 'adicionada às favoritas.' : 'removida das favoritas.'}${storageAvailable ? '' : ' Exporte antes de fechar.'}`);
    }
    if (button.dataset.compare) {
      const id = button.dataset.compare;
      if (comparison.includes(id)) comparison = comparison.filter(value => value !== id);
      else if (comparison.length < 2) comparison.push(id);
      else { announce('Já há duas referências. Remova uma seleção ou limpe a comparação.'); return; }
      updateDock();
      announce(comparison.length === 2 ? 'Duas selecionadas. Use Comparar na barra inferior.' : 'Selecione mais uma referência para comparar.');
    }
    if (button.hasAttribute('data-zoom')) {
      const zoomed = button.closest('figure').classList.toggle('zoomed');
      button.setAttribute('aria-pressed', String(zoomed));
      button.textContent = zoomed ? 'Ajustar à janela' : 'Ler em tamanho maior';
    }
  });
  document.addEventListener('error', event => {
    if (!(event.target instanceof HTMLImageElement)) return;
    const image = event.target;
    const placeholder = document.createElement('span');
    placeholder.className = 'image-unavailable';
    placeholder.textContent = 'Imagem indisponível neste arquivo. Abra a análise e consulte o link da fonte.';
    image.replaceWith(placeholder);
  }, true);
  $('filters').addEventListener('submit', event => event.preventDefault());
  $('filters').addEventListener('change', renderGrid);
  function clearFilters() { $('stage').value = 'all'; $('app').value = 'all'; $('selection').value = 'all'; renderGrid(); }
  $('reset').addEventListener('click', clearFilters);
  $('show-all').addEventListener('click', () => { clearFilters(); $('stage').focus(); });
  $('theme').addEventListener('click', () => { theme = theme === 'dark' ? 'light' : 'dark'; applyTheme(); persist(); });
  $('clear-compare').addEventListener('click', () => { comparison = []; updateDock(); announce('Comparação limpa. Favoritas preservadas.'); });
  $('compare').addEventListener('click', event => {
    if (comparison.length !== 2) return;
    showDialog('Comparar referências', `<div class="compare-grid">${comparison.map(id => { const ref = byId.get(id); return `<article class="compare-panel"><h3>${ref.id} · ${escape(ref.app)}<br>${escape(ref.title)}</h3>${figure(ref)}${notes(ref)}</article>`; }).join('')}</div>`, event.currentTarget);
  });
  $('close-viewer').addEventListener('click', () => $('viewer').close());
  $('viewer').addEventListener('keydown', event => {
    if (event.key !== 'Tab') return;
    const controls = [...$('viewer').querySelectorAll('button:not([disabled]),a[href],select,input,textarea,[tabindex="0"]')]
      .filter(element => element.getClientRects().length > 0);
    const first = controls[0], last = controls[controls.length - 1];
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
  });
  $('viewer').addEventListener('close', () => {
    $('viewer-content').replaceChildren();
    if (lastTrigger?.isConnected) lastTrigger.focus(); else $('selection').focus();
  });
  $('export').addEventListener('click', () => {
    if (!favorites.size) return;
    const selected = references.filter(ref => favorites.has(ref.id));
    const text = ['# MoveMind — referências escolhidas', '', `Pesquisa: ${date}. Exportação: ${new Date().toISOString().slice(0, 10)}.`, '', 'Favoritas indicam interesse; não significam aprovação de todas as funcionalidades do aplicativo.', '', ...selected.flatMap(ref => [`## ${ref.id} — ${ref.app}: ${ref.title}`, '', `- Etapa: ${ref.stages.map(s => stageNames[s]).join(', ')}.`, `- Fonte: [${sources[ref.source].title}](${sources[ref.source].url})`, `- Aproveitar: ${ref.adopt}`, `- Adaptar: ${ref.adapt}`, `- Limite: ${ref.limit}`, '- Minha observação: ', '']), '## Para fechar o Plano 2', '', '- Registrar: referências preferidas e ajustes desejados.', '- Análise: organização e movimento desejados; sem percentual fictício.', '- Manter os tokens e a identidade MoveMind.', ''].join('\n');
    const blob = new Blob([text], { type: 'text/markdown;charset=utf-8' });
    const url = URL.createObjectURL(blob), link = document.createElement('a');
    link.href = url; link.download = 'movemind-referencias-escolhidas.md'; document.body.append(link); link.click(); link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
    announce('Seleção exportada. Você pode anotar suas preferências no Markdown.');
  });
  [...new Set(references.map(ref => ref.app))].sort((a,b) => a.localeCompare(b, 'pt-BR')).forEach(app => {
    const option = document.createElement('option'); option.value = app; option.textContent = app; $('app').append(option);
  });
  $('sources').innerHTML = Object.values(sources).map(source => `<article class="source"><span class="source-kind">${escape(source.app)} · ${escape(source.kind)}</span><p><a href="${escape(source.url)}" target="_blank" rel="noopener noreferrer">${escape(source.title)} ↗</a></p><p>${escape(source.note)}</p></article>`).join('');
  applyTheme();
  renderGrid();
})();
