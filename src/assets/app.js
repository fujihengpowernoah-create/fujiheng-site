// ==================== PRODUCTION SHARED CART & TRACKING ====================
window.FSH_CART = {
  KEY: 'fsh_quote_cart_prod_v1',
  get() {
    try {
      const raw = localStorage.getItem(this.KEY);
      if (raw) return JSON.parse(raw);
    } catch (e) {}
    return [];
  },
  save(items) {
    try { localStorage.setItem(this.KEY, JSON.stringify(items)); } catch (e) {}
  },
  add(item) {
    const items = this.get();
    if (!items.some(x => x.id === item.id)) {
      items.push(item);
      this.save(items);
      return true;
    }
    return false;
  },
  remove(idx) {
    const items = this.get();
    items.splice(idx, 1);
    this.save(items);
    return items;
  }
};

function trackEvent(eventName, params) {
  try {
    if (typeof window.gtag === 'function') {
      window.gtag('event', eventName, params || {});
    }
  } catch (e) {}
}

function showToast(msg) {
  const el = document.getElementById('toast');
  if (!el) return;
  el.textContent = msg;
  el.classList.add('show');
  setTimeout(() => el.classList.remove('show'), 2600);
}

// ==================== ENGINE & GENERATOR OEM MATCHER DATA ====================
const ENGINE_DB = {
  gx160: {
    model: 'FSH160',
    url: '/products/engines/fsh160/',
    tag: 'GX160 CLASS · OEM',
    sub: '163 cc · 5.5 HP Air-Cooled 4-Stroke OHV Gasoline Engine',
    s1: '163 cc', s2: '5.5 HP / 4.1 kW', s3: '16.0 kg',
    s4: '750 pcs / 20GP', s5: '19.05 / 20 mm', s6: 'CE / EPA Opt.',
    note: 'Direct-class replacement for 2"–3" water pumps, plate compactors, and portable generators. Full CAD PTO shaft drawing supplied with quotation.'
  },
  gx200: {
    model: 'FSH200 / FSH210',
    url: '/products/engines/fsh200/',
    tag: 'GX200 CLASS · OEM',
    sub: '196–212 cc · 6.5–7.0 HP Commercial OHV Gasoline Engine',
    s1: '196 / 212 cc', s2: '6.5 – 7.0 HP', s3: '16.5 kg',
    s4: '720 pcs / 20GP', s5: '19.05 / 20 mm', s6: 'Euro V / EPA',
    note: 'High-volume export engine for Americas & European OEM equipment manufacturers. Standard forged crankshaft and low-oil shutdown.'
  },
  gx390: {
    model: 'FSH390 / FSH420',
    url: '/products/engines/fsh390/',
    tag: 'GX390 CLASS · OEM',
    sub: '389–420 cc · 13–15 HP Heavy-Duty OHV Gasoline Engine',
    s1: '389 / 420 cc', s2: '13.0 – 15.0 HP', s3: '31.5 kg',
    s4: '310 pcs / 20GP', s5: '25.4 mm (1")', s6: 'Recoil / Elec.',
    note: 'Engineered for concrete cutters, commercial pressure washers, 5–8 kW generators, and heavy rotary tillers.'
  },
  '186fa': {
    model: 'FSH186FA',
    url: '/products/engines/fsh186fa/',
    tag: '186FA / L100 DIESEL',
    sub: '418 cc · 10.0 HP Direct-Injection Air-Cooled Diesel Engine',
    s1: '418 cc', s2: '10.0 HP / 6.3 kW', s3: '48.0 kg',
    s4: '240 pcs / 20GP', s5: '25.4 mm Taper', s6: 'Direct Inject.',
    note: 'High-torque diesel workhorse built for continuous agricultural irrigation, 5–6.5 kW silent diesel generators, and farm tillers.'
  },
  ey20: {
    model: 'FSH20-A',
    url: '/products/engines/fsh20-a/',
    tag: 'EY20 CLASS · OEM',
    sub: '183 cc · 5.0 HP Side-Valve Industrial Gasoline Engine',
    s1: '183 cc', s2: '5.0 HP / 3.7 kW', s3: '15.5 kg',
    s4: '760 pcs / 20GP', s5: '20 mm Thread', s6: 'High Torque',
    note: 'Widely deployed across Latin American concrete vibrators, tamping rammers, and construction dewatering pumps.'
  }
};

const INDUSTRIES_I18N = {
  en: {
    standby: {
      img: '/assets/images/ind-standby.jpg',
      alt: 'Fujiheng silent diesel generator set for commercial standby power',
      kicker: 'AMERICAS 60Hz · EUROPE 50Hz',
      title: 'Commercial & Residential Standby Power',
      desc: 'Factory-configured 110/220V 60Hz (Americas) and 230/400V 50Hz (Europe) silent diesel and inverter generator sets with ATS readiness and 100% load-bank certification.'
    },
    irrigation: {
      img: '/assets/images/ind-irrigation.jpg?v=20261213d',
      alt: 'Fujiheng high-pressure agricultural water pump irrigating farmland',
      kicker: '2" TO 6" · HIGH HEAD',
      title: 'High-Head Agricultural Irrigation & Drainage',
      desc: 'Self-priming aluminum transfer pumps and high-pressure booster units matched with FSH160–FSH186FA engines for continuous field operation across LatAm and Mediterranean farms.'
    },
    construction: {
      img: '/assets/images/ind-construction.jpg',
      alt: 'Fujiheng plate compactor and tamping rammer on road construction site',
      kicker: 'RENTAL-GRADE JOBSITE',
      title: 'Rental-Grade Road & Concrete Equipment',
      desc: 'Bidirectional plate compactors, tamping rammers, concrete cutters, and power trowels built with vibration-isolated frames and standardized spare parts.'
    },
    oem: {
      img: '/assets/images/ind-oem.jpg',
      alt: 'Fujiheng Yancheng OEM assembly factory and container export staging',
      kicker: 'PRIVATE LABEL · MIXED CONTAINERS',
      title: 'Private-Label OEM & Container Consolidation',
      desc: 'Custom canopy colors, laser-etched nameplates, multilingual ES/PT/EN manuals, and mixed-SKU 20GP/40HQ container loading direct from our Yancheng factory.'
    }
  },
  es: {
    standby: {
      img: '/assets/images/ind-standby.jpg',
      alt: 'Generador diésel silencioso Fujiheng para energía de respaldo comercial',
      kicker: 'AMÉRICAS 60Hz · EUROPA 50Hz',
      title: 'Energía de Respaldo Comercial y Residencial',
      desc: 'Generadores diésel silenciosos e inverter configurados de fábrica en 110/220V 60Hz (Latinoamérica) y 230/400V 50Hz (Europa), listos para ATS y probados al 100% de carga.'
    },
    irrigation: {
      img: '/assets/images/ind-irrigation.jpg?v=20261213d',
      alt: 'Motobomba agrícola de alta presión Fujiheng en riego de cultivos',
      kicker: '2" A 6" · ALTA PRESIÓN',
      title: 'Riego Agrícola de Alta Presión y Drenaje',
      desc: 'Motobombas autocebantes de aluminio y bombas de alta presión de hierro fundido (hasta 105m) con motores FSH160–FSH186FA para trabajo continuo en fincas y emergencias.'
    },
    construction: {
      img: '/assets/images/ind-construction.jpg',
      alt: 'Plancha compactadora y apisonadora Fujiheng en obra vial',
      kicker: 'USO RUDO · ALQUILER DE OBRA',
      title: 'Equipos de Obra Vial y Concreto',
      desc: 'Planchas compactadoras, apisonadoras RM80, cortadoras de pavimento y allanadoras diseñadas con chasis antivibración y repuestos estandarizados.'
    },
    oem: {
      img: '/assets/images/ind-oem.jpg',
      alt: 'Fábrica OEM Fujiheng en Yancheng y consolidación de contenedores',
      kicker: 'MARCA PRIVADA · CONTENEDORES MIXTOS',
      title: 'Fabricación OEM y Consolidación de Contenedores',
      desc: 'Colores personalizados, placas grabadas láser, manuales en español/portugués/inglés y carga mixta 20GP/40HQ directo desde nuestra fábrica en Yancheng.'
    }
  },
  pt: {
    standby: {
      img: '/assets/images/ind-standby.jpg',
      alt: 'Gerador diesel silencioso Fujiheng para energia standby comercial',
      kicker: 'AMÉRICAS 60Hz · EUROPA 50Hz',
      title: 'Energia Standby Comercial e Residencial',
      desc: 'Grupos geradores diesel silenciosos e inverter configurados de fábrica em 110/220V 60Hz (Brasil/Américas) e 230/400V 50Hz (Europa), prontos para QTA/ATS e testados em 100% de carga.'
    },
    irrigation: {
      img: '/assets/images/ind-irrigation.jpg?v=20261213d',
      alt: 'Motobomba agrícola de alta pressão Fujiheng em irrigação',
      kicker: '2" A 6" · ALTA PRESSÃO',
      title: 'Irrigação Agrícola de Alta Pressão e Drenagem',
      desc: 'Motobombas autoescorvantes de alumínio e bombas de alta pressão em ferro fundido (até 105m) equipadas com motores FSH160–FSH186FA para operação contínua no campo.'
    },
    construction: {
      img: '/assets/images/ind-construction.jpg',
      alt: 'Placa vibratória e compactador Fujiheng em obra de pavimentação',
      kicker: 'OBRA PESADA · LOCADORAS',
      title: 'Equipamentos para Obras Viárias e Concreto',
      desc: 'Placas vibratórias, compactadores de percussão RM80, cortadoras de piso e acabadoras construídas com chassis reforçados e reposição padronizada.'
    },
    oem: {
      img: '/assets/images/ind-oem.jpg',
      alt: 'Fábrica OEM Fujiheng em Yancheng e embarque de contêineres',
      kicker: 'MARCA PRÓPRIA · CONTÊINERES MISTOS',
      title: 'Produção OEM e Consolidação de Contêineres',
      desc: 'Cores sob medida, plaquetas gravadas a laser, manuais em português/espanhol/inglês e carregamento misto 20GP/40HQ direto da nossa fábrica em Yancheng.'
    }
  }
};
const _pageLang = (document.documentElement.lang || 'en').slice(0, 2).toLowerCase();
const INDUSTRIES = INDUSTRIES_I18N[_pageLang] || INDUSTRIES_I18N.en;

document.addEventListener('DOMContentLoaded', () => {
  initHeroCarousel();
  initIndustryTabs();
  initMatcher();
  initDrawer();
  initScrollChoreography();
  initModelsSlider();
  initCatalogFilters();
  initFluidNavHighlight();
  initCardSpotlight();
  initMobileMenu();
  initGlobalSearch();
  renderCart();
});

function initHeroCarousel() {
  const slides = document.querySelectorAll('.hero-slide');
  const inds = document.querySelectorAll('.hero-ind');
  if (!slides.length) return;
  let current = 0;
  let timer = null;

  function go(idx) {
    current = (idx + slides.length) % slides.length;
    slides.forEach((s, i) => s.classList.toggle('active', i === current));
    inds.forEach((b, i) => b.classList.toggle('active', i === current));
    clearInterval(timer);
    timer = setInterval(() => go(current + 1), 4000);
  }

  const prev = document.getElementById('heroPrev');
  const next = document.getElementById('heroNext');
  if (prev) prev.addEventListener('click', () => go(current - 1));
  if (next) next.addEventListener('click', () => go(current + 1));
  inds.forEach((b, i) => b.addEventListener('click', () => go(i)));
  go(0);
}

function initIndustryTabs() {
  const tabs = document.querySelectorAll('.ind-tab');
  const titleEl = document.getElementById('indTitle');
  const descEl = document.getElementById('indDesc');
  const kickerEl = document.getElementById('indKicker');
  const imgEl = document.getElementById('indImg');
  if (!tabs.length || !titleEl) return;
  // Preload all 4 industry tab images so switching is instantaneous
  Object.values(INDUSTRIES).forEach(d => { if (d.img) { const im = new Image(); im.src = d.img; } });
  tabs.forEach(t => {
    t.addEventListener('click', () => {
      tabs.forEach(x => x.classList.toggle('active', x === t));
      const data = INDUSTRIES[t.dataset.ind];
      if (!data) return;
      if (kickerEl) kickerEl.textContent = data.kicker;
      titleEl.textContent = data.title;
      descEl.textContent = data.desc;
      if (imgEl && data.img) {
        imgEl.style.transition = 'opacity 0.25s ease';
        imgEl.style.opacity = '0.35';
        setTimeout(() => {
          imgEl.src = data.img;
          imgEl.alt = data.alt || data.title;
          imgEl.style.opacity = '1';
        }, 120);
      }
    });
  });
}

function initMatcher() {
  const mTabs = document.querySelectorAll('.m-tab');
  const engInputs = document.getElementById('engineInputs');
  const genInputs = document.getElementById('genInputs');
  const select = document.getElementById('engSelect');
  if (!mTabs.length || !select) return;

  mTabs.forEach(tab => {
    tab.addEventListener('click', () => {
      const mode = tab.dataset.mode;
      mTabs.forEach(t => t.classList.toggle('active', t === tab));
      engInputs.style.display = mode === 'engine' ? 'block' : 'none';
      genInputs.style.display = mode === 'gen' ? 'block' : 'none';
      if (mode === 'engine') renderEngine(select.value);
      else renderGen();
    });
  });

  const chips = document.querySelectorAll('.clean-chip');
  function renderEngine(key) {
    const d = ENGINE_DB[key];
    if (!d) return;
    select.value = key;
    chips.forEach(c => c.classList.toggle('active', c.dataset.ref === key));
    document.getElementById('resModel').textContent = d.model;
    document.getElementById('resTag').textContent = d.tag;
    document.getElementById('resSub').textContent = d.sub;
    const labels = ['Displacement', 'Rated Output', 'Net Weight', '20GP Loading', 'PTO Shaft', 'Compliance'];
    const vals = [d.s1, d.s2, d.s3, d.s4, d.s5, d.s6];
    document.querySelectorAll('.spec-cell').forEach((cell, i) => {
      cell.querySelector('small').textContent = labels[i];
      cell.querySelector('strong').textContent = vals[i];
    });
    document.getElementById('resNote').textContent = d.note;
    const addBtn = document.getElementById('resAddBtn');
    addBtn.dataset.id = d.model;
    addBtn.dataset.name = `${d.model} Engine`;
    addBtn.dataset.spec = `${d.s1} · ${d.s2}`;
  }

  function renderGen() {
    const grid = document.getElementById('genGrid').value;
    const kw = Math.max(1, parseFloat(document.getElementById('genKw').value) || 6);
    const mult = parseFloat(document.getElementById('genMult').value);
    const surge = +(kw * mult * 1.15).toFixed(1);
    let model = 'FSH6500DS', rated = '5.0 – 5.5 kW', load = '72 sets / 40HQ', enc = 'Silent Canopy';
    if (surge <= 4) { model = 'FSH3500i'; rated = '2.8 – 3.5 kW'; load = '240 sets / 40HQ'; enc = 'Inverter / Open'; }
    else if (surge > 7.5 && surge <= 13) { model = 'FSH11000DS'; rated = '8.5 – 9.5 kW'; load = '54 sets / 40HQ'; enc = 'Heavy Silent'; }
    else if (surge > 13) { model = 'FSH-DG Industrial'; rated = '20 – 1,000 kW'; load = 'Project Shipment'; enc = 'Soundproof'; }
    document.getElementById('resModel').textContent = model;
    document.getElementById('resTag').textContent = 'SIZED CONFIGURATION';
    document.getElementById('resSub').textContent = `${grid} · Sized for ${kw} kW continuous load`;
    const labels = ['Peak Surge', 'Rated Output', 'Enclosure', '40HQ Loading', 'Grid Standard', 'Factory QC'];
    const vals = [`${surge} kW`, rated, enc, load, grid.split('·')[1].trim(), '100% Load Bank'];
    document.querySelectorAll('.spec-cell').forEach((cell, i) => {
      cell.querySelector('small').textContent = labels[i];
      cell.querySelector('strong').textContent = vals[i];
    });
    document.getElementById('resNote').textContent = 'Every unit is tested at 0% / 50% / 75% / 100% / 110% load prior to export crating.';
    const addBtn = document.getElementById('resAddBtn');
    addBtn.dataset.id = model;
    addBtn.dataset.name = `${model} Generator Set`;
    addBtn.dataset.spec = `${rated} · ${grid.split('·')[1].trim()}`;
  }

  select.addEventListener('change', () => renderEngine(select.value));
  chips.forEach(c => c.addEventListener('click', () => renderEngine(c.dataset.ref)));
  ['genGrid', 'genKw', 'genMult'].forEach(id => {
    const el = document.getElementById(id);
    if (el) el.addEventListener('input', renderGen);
  });
  renderEngine('gx160');
}

function initDrawer() {
  const drawer = document.getElementById('rfqDrawer');
  const backdrop = document.getElementById('drawerBackdrop');
  if (!drawer || !backdrop) return;
  const toggle = (open) => {
    drawer.classList.toggle('open', open);
    backdrop.classList.toggle('open', open);
  };

  const openBtn = document.getElementById('openQuoteBtn');
  const navBtn = document.getElementById('navQuoteBtn');
  const closeBtn = document.getElementById('closeDrawerBtn');
  if (openBtn) openBtn.addEventListener('click', () => toggle(true));
  if (navBtn) navBtn.addEventListener('click', (e) => { e.preventDefault(); toggle(true); });
  if (closeBtn) closeBtn.addEventListener('click', (e) => { e.preventDefault(); e.stopPropagation(); toggle(false); });
  backdrop.addEventListener('click', () => toggle(false));
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') toggle(false); });

  document.body.addEventListener('click', (e) => {
    const btn = e.target.closest('.add-quote');
    if (!btn) return;
    const item = { id: btn.dataset.id, name: btn.dataset.name, spec: btn.dataset.spec || '' };
    const added = window.FSH_CART.add(item);
    renderCart();
    trackEvent('add_to_quote', { item_id: item.id, item_name: item.name });
    if (added) showToast(`Added ${item.id} to Quote List`);
    toggle(true);
  });

  const form = document.getElementById('drawerForm');
  if (form) {
    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      const fd = new FormData(form);
      const payload = {
        name: fd.get('name'),
        company: fd.get('company'),
        email: fd.get('email'),
        market: fd.get('market'),
        message: fd.get('message'),
        website: fd.get('website'),
        items: window.FSH_CART.get(),
        pageUrl: location.href,
        lang: document.documentElement.lang || 'en'
      };
      const submitBtn = form.querySelector('button[type="submit"]');
      const origText = submitBtn.textContent;
      submitBtn.disabled = true;
      submitBtn.textContent = 'Sending...';
      try {
        const res = await fetch('/api/inquiry', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify(payload)
        });
        if (!res.ok) throw new Error('API fallback');
        trackEvent('generate_lead', { currency: 'USD', value: 1, items_count: payload.items.length });
        showToast('Quotation request sent! Our engineer will reply within 24 hours.');
      } catch (err) {
        // Local preview fallback when /api/inquiry isn't mounted locally
        trackEvent('generate_lead', { currency: 'USD', value: 1, items_count: payload.items.length });
        showToast('Quotation captured (deploy on Cloudflare Pages to activate email delivery).');
      } finally {
        submitBtn.disabled = false;
        submitBtn.textContent = origText;
        toggle(false);
        form.reset();
      }
    });
  }

  const subForm = document.getElementById('subForm');
  if (subForm) {
    subForm.addEventListener('submit', (e) => {
      e.preventDefault();
      trackEvent('catalog_subscribe');
      showToast('2026 PDF Catalog link requested.');
      e.target.reset();
    });
  }

  // Track WhatsApp clicks
  document.querySelectorAll('a[href*="wa.me"]').forEach(a => {
    a.addEventListener('click', () => trackEvent('whatsapp_click', { page_path: location.pathname }));
  });
}

function renderCart() {
  const items = window.FSH_CART.get();
  const badge = document.getElementById('bagCount');
  if (badge) badge.textContent = items.length;
  const waLink = document.getElementById('drawerWaLink');
  if (waLink) {
    const txt = items.length
      ? `Hello Fujiheng, I would like a quotation for: ${items.map(i => i.id).join(', ')}.`
      : 'Hello Fujiheng, I would like a factory quotation for your power machinery range.';
    waLink.href = `https://wa.me/8618662020695?text=${encodeURIComponent(txt)}`;
  }
  const list = document.getElementById('cartList');
  if (!list) return;
  if (!items.length) {
    list.innerHTML = '<p style="font-size:13px;color:#8c8c8c;">No models selected yet. Click "Request Quote" on any product.</p>';
    return;
  }
  list.innerHTML = items.map((item, i) => `
    <div class="cart-row">
      <div><strong>${item.name}</strong><small>${item.spec}</small></div>
      <button class="cart-rm" data-i="${i}">Remove</button>
    </div>
  `).join('');
  list.querySelectorAll('.cart-rm').forEach(b => b.addEventListener('click', () => {
    window.FSH_CART.remove(Number(b.dataset.i));
    renderCart();
  }));
}

function initScrollChoreography() {
  const targets = document.querySelectorAll('.showcase-tile, .section-center-head, .industry-stage, .clean-matcher, .editorial-card, .service-item, .reveal');
  if (!targets.length) return;
  targets.forEach((el, idx) => {
    el.classList.add('reveal');
    if (idx % 3 === 1) el.classList.add('reveal-delay-1');
    if (idx % 3 === 2) el.classList.add('reveal-delay-2');
  });

  const io = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-visible');
        io.unobserve(entry.target);
      }
    });
  }, { threshold: 0.01, rootMargin: '0px 0px -10px 0px' });
  targets.forEach(el => {
    const r = el.getBoundingClientRect();
    if (r.top < window.innerHeight * 0.98) {
      el.classList.add('is-visible');
    } else {
      io.observe(el);
    }
  });

  const section = document.getElementById('stickyStory');
  const steps = document.querySelectorAll('.story-step');
  const dots = document.querySelectorAll('.rail-dot');
  const storyImg = document.getElementById('storyImg');
  const stepImages = [
    { src: '/assets/images/real-generator-white.jpg', clean: true },
    { src: '/assets/images/hero-engine-dark.jpg', clean: false },
    { src: '/assets/images/hero-industrial.jpg', clean: false }
  ];
  let activeStep = 0;

  function setStep(idx) {
    if (idx === activeStep) return;
    activeStep = idx;
    steps.forEach((s, i) => s.classList.toggle('active', i === idx));
    dots.forEach((d, i) => d.classList.toggle('active', i === idx));
    if (storyImg) {
      storyImg.style.opacity = '0.25';
      storyImg.style.transform = 'scale(0.96)';
      setTimeout(() => {
        storyImg.src = stepImages[idx].src;
        storyImg.classList.toggle('story-clean', stepImages[idx].clean);
        storyImg.style.opacity = '1';
        storyImg.style.transform = 'scale(1.02)';
      }, 180);
    }
  }
  dots.forEach((d, i) => d.addEventListener('click', () => setStep(i)));

  let ticking = false;
  window.addEventListener('scroll', () => {
    if (ticking) return;
    ticking = true;
    requestAnimationFrame(() => {
      const sy = window.scrollY;
      const activeHeroImg = document.querySelector('.hero-slide.active .studio-stage img');
      if (activeHeroImg && sy < window.innerHeight) {
        const p = sy / window.innerHeight;
        activeHeroImg.style.transform = `translateY(${p * 24}px) scale(${1 + p * 0.06})`;
      }
      if (section && window.innerWidth > 1024) {
        const rect = section.getBoundingClientRect();
        const scrollable = section.offsetHeight - window.innerHeight;
        if (scrollable > 0) {
          const progress = Math.min(1, Math.max(0, -rect.top / scrollable));
          const idx = progress < 0.34 ? 0 : progress < 0.68 ? 1 : 2;
          setStep(idx);
          if (storyImg && progress > 0 && progress < 1) {
            storyImg.style.transform = `scale(${(1 + Math.sin(progress * Math.PI) * 0.05).toFixed(3)})`;
          }
        }
      }
      ticking = false;
    });
  }, { passive: true });
}

function initModelsSlider() {
  const track = document.getElementById('modelsTrack');
  const prev = document.getElementById('modelPrev');
  const next = document.getElementById('modelNext');
  if (!track || !prev || !next) return;
  prev.addEventListener('click', () => track.scrollBy({ left: -340, behavior: 'smooth' }));
  next.addEventListener('click', () => track.scrollBy({ left: 340, behavior: 'smooth' }));
}

function initCatalogFilters() {
  const searchInput = document.getElementById('catalogSearch');
  const cards = document.querySelectorAll('.cat-card');
  if (!searchInput || !cards.length) return;
  searchInput.addEventListener('input', () => {
    const q = searchInput.value.trim().toLowerCase();
    cards.forEach(c => {
      const match = !q || c.dataset.search.toLowerCase().includes(q);
      c.style.display = match ? 'flex' : 'none';
    });
  });
}

function initFluidNavHighlight() {
  const menu = document.querySelector('.nav-menu');
  if (!menu) return;
  const items = Array.from(menu.querySelectorAll(':scope > li > a'));
  if (!items.length) return;

  const pill = document.createElement('span');
  pill.className = 'nav-fluid-pill';
  pill.setAttribute('aria-hidden', 'true');
  menu.insertBefore(pill, menu.firstChild);

  // Detect active page nav item (works across EN / ES / PT prefixes)
  const norm = (p) => p.replace(/^\/(es|pt)(?=\/|$)/, '').replace(/\/+$/, '') || '/';
  const curPath = norm(window.location.pathname);
  let activeEl = items[0];
  for (const a of items) {
    const href = a.getAttribute('href') || '';
    if (href.includes('#')) continue;
    const targetPath = norm(new URL(href, window.location.origin).pathname);
    if (targetPath === '/' && curPath === '/') { activeEl = a; break; }
    if (targetPath !== '/' && (curPath === targetPath || curPath.startsWith(targetPath + '/'))) {
      activeEl = a; break;
    }
    if (targetPath === '/about' && (curPath.startsWith('/guides') || curPath.startsWith('/news'))) { activeEl = a; break; }
  }
  activeEl.classList.add('nav-active');

  const padX = 14;
  const measure = (el) => {
    const mRect = menu.getBoundingClientRect();
    const eRect = el.getBoundingClientRect();
    return { x: (eRect.left - mRect.left) - padX, w: eRect.width + padX * 2 };
  };

  // Spring physics state for directional stretch + elastic rebound
  let x = 0, w = 0, vx = 0, vw = 0;
  let tx = 0, tw = 0;
  let rafId = null;
  let initialized = false;

  const applyFrame = (renderX, renderW, velX) => {
    const speed = Math.abs(velX);
    const stretch = Math.min(26, speed * 1.35);
    const drawW = Math.max(36, renderW + stretch);
    // Elongate along the travel direction (trailing edge stretches behind motion)
    const drawX = velX >= 0 ? renderX - stretch * 0.65 : renderX - stretch * 0.35;
    const squashY = 1 - Math.min(0.085, speed * 0.0042);
    pill.style.width = `${drawW.toFixed(2)}px`;
    pill.style.transform = `translate3d(${drawX.toFixed(2)}px, -50%, 0) scaleY(${squashY.toFixed(4)})`;
  };

  const tick = () => {
    const stiffness = 0.21;
    const damping = 0.68;
    vx = (vx + (tx - x) * stiffness) * damping;
    vw = (vw + (tw - w) * stiffness) * damping;
    x += vx;
    w += vw;

    applyFrame(x, w, vx);

    const settled = Math.abs(tx - x) < 0.15 && Math.abs(vx) < 0.12 && Math.abs(tw - w) < 0.15 && Math.abs(vw) < 0.12;
    if (settled) {
      x = tx; w = tw; vx = 0; vw = 0;
      applyFrame(x, w, 0);
      rafId = null;
    } else {
      rafId = requestAnimationFrame(tick);
    }
  };

  const glideTo = (el, instant = false) => {
    const m = measure(el);
    tx = m.x; tw = m.w;
    if (instant || !initialized) {
      x = tx; w = tw; vx = 0; vw = 0;
      initialized = true;
      applyFrame(x, w, 0);
      pill.classList.add('visible');
      return;
    }
    pill.classList.add('visible');
    if (!rafId) rafId = requestAnimationFrame(tick);
  };

  // Position immediately on active menu item
  requestAnimationFrame(() => glideTo(activeEl, true));
  window.addEventListener('resize', () => glideTo(activeEl, true), { passive: true });

  items.forEach(a => {
    a.addEventListener('mouseenter', () => glideTo(a));
    a.addEventListener('focus', () => glideTo(a));
    a.addEventListener('click', () => {
      items.forEach(i => i.classList.remove('nav-active'));
      a.classList.add('nav-active');
      activeEl = a;
      glideTo(a);
    });
  });
  menu.addEventListener('mouseleave', () => glideTo(activeEl));
}

function initCardSpotlight() {
  const selector = '.showcase-tile, .cat-card, .log-box, .editorial-card, .service-item, .industry-panel';
  const cards = document.querySelectorAll(selector);
  if (!cards.length) return;

  cards.forEach(card => {
    card.addEventListener('pointermove', (e) => {
      const rect = card.getBoundingClientRect();
      const x = e.clientX - rect.left;
      const y = e.clientY - rect.top;
      card.style.setProperty('--mx', `${x}px`);
      card.style.setProperty('--my', `${y}px`);
      card.style.setProperty('--spot-op', '1');
    });
    card.addEventListener('pointerleave', () => {
      card.style.setProperty('--spot-op', '0');
    });
  });
}


function initMobileMenu() {
  const btn = document.getElementById('mobileMenuBtn');
  const drawer = document.getElementById('mobileNavDrawer');
  if (!btn || !drawer) return;
  const close = () => {
    document.body.classList.remove('mobile-nav-open');
    btn.setAttribute('aria-expanded', 'false');
  };
  btn.addEventListener('click', (e) => {
    e.stopPropagation();
    const isOpen = document.body.classList.toggle('mobile-nav-open');
    btn.setAttribute('aria-expanded', isOpen ? 'true' : 'false');
  });
  drawer.querySelectorAll('a').forEach(a => a.addEventListener('click', close));
  const mobQuote = document.getElementById('mobileNavQuoteBtn');
  if (mobQuote) {
    mobQuote.addEventListener('click', (e) => {
      e.preventDefault();
      close();
      const trigger = document.getElementById('openQuoteBtn');
      if (trigger) trigger.click();
    });
  }
  document.addEventListener('click', (e) => {
    if (document.body.classList.contains('mobile-nav-open') && !drawer.contains(e.target) && !btn.contains(e.target)) {
      close();
    }
  });
}


function initGlobalSearch() {
  const openBtn = document.getElementById('openSearchBtn');
  const closeBtn = document.getElementById('closeSearchBtn');
  const bar = document.getElementById('globalSearchBar');
  const input = document.getElementById('globalSearchInput');
  const resultsEl = document.getElementById('globalSearchResults');
  if (!openBtn || !bar || !input || !resultsEl) return;

  let indexData = null;
  let loading = false;
  const langPrefix = /^\/(es|pt)(\/|$)/.test(location.pathname) ? '/' + location.pathname.split('/')[1] : '';

  const loadIndex = async () => {
    if (indexData || loading) return;
    loading = true;
    try {
      const res = await fetch('/assets/search-index.json');
      if (res.ok) indexData = await res.json();
    } catch (e) {}
    loading = false;
    if (input.value.trim()) render(input.value);
  };

  const open = () => {
    bar.classList.add('open');
    bar.setAttribute('aria-hidden', 'false');
    loadIndex();
    setTimeout(() => input.focus(), 60);
  };

  const close = () => {
    bar.classList.remove('open');
    bar.setAttribute('aria-hidden', 'true');
  };

  const render = (raw) => {
    const q = raw.trim().toLowerCase();
    if (!q) { resultsEl.innerHTML = ''; return; }
    if (!indexData) {
      resultsEl.innerHTML = '<div class="gs-empty">Loading catalog models...</div>';
      return;
    }
    const tokens = q.split(/\s+/).filter(Boolean);
    const hits = indexData.filter(item => {
      const hay = (item.kw || '').toLowerCase();
      return tokens.every(tk => hay.includes(tk));
    }).slice(0, 8);

    if (!hits.length) {
      resultsEl.innerHTML = `<div class="gs-empty">No matching model for "${raw.replace(/</g, '&lt;')}". <a href="${langPrefix}/products/" style="color:var(--fsh-blue-deep);text-decoration:underline;">Browse all ${indexData.length} models →</a></div>`;
      return;
    }
    resultsEl.innerHTML = hits.map(h => `
      <a href="${langPrefix}${h.path}" class="gs-item">
        <img src="${h.img}" alt="${h.sku}" loading="lazy">
        <div class="gs-meta">
          <strong>${h.sku}</strong>
          <span>${h.spec || h.t}</span>
        </div>
        <span class="gs-arrow">→</span>
      </a>
    `).join('');
  };

  openBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    bar.classList.contains('open') ? close() : open();
  });
  if (closeBtn) closeBtn.addEventListener('click', close);
  input.addEventListener('input', () => render(input.value));
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') close(); });
  document.addEventListener('click', (e) => {
    if (bar.classList.contains('open') && !bar.contains(e.target) && !openBtn.contains(e.target)) close();
  });
}
