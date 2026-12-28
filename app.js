const menuToggle = document.getElementById('menuToggle');
const nav = document.getElementById('mainNav');
menuToggle?.addEventListener('click', () => nav.classList.toggle('open'));
document.getElementById('year').textContent = new Date().getFullYear();

const config = window.AGRICANVAS_CONFIG || {};
const hasSupabase = Boolean(config.supabaseUrl && config.supabasePublishableKey && window.supabase);
const db = hasSupabase ? window.supabase.createClient(config.supabaseUrl, config.supabasePublishableKey) : null;

function escapeHtml(value = '') {
  return String(value).replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
}

async function loadDatabaseContent() {
  if (!db) return;
  try {
    const { data: industries, error: industryError } = await db
      .from('industries').select('name, description, slug').order('name').limit(30);
    if (!industryError && industries?.length) {
      document.getElementById('industryGrid').innerHTML = industries.map((item, i) => `
        <article class="industry-card ${i === 0 ? 'feature' : ''}">
          <div class="sector-art art-${['seeds','machinery','food','digital','inputs','water'][i % 6]}">🌱</div>
          <div class="card-meta">AGRICULTURE INDUSTRY</div>
          <h3>${escapeHtml(item.name)}</h3>
          <p>${escapeHtml(item.description || 'Industry overview and business ecosystem.')}</p>
          <a href="#knowledge">Explore sector ↗</a>
        </article>`).join('');
    }

    const { data: startups, error: startupError } = await db
      .from('companies')
      .select('name, description, website_url, organisation_type, countries(name, region)')
      .eq('verification_status', 'verified')
      .order('name').limit(40);
    if (!startupError && startups?.length) {
      document.getElementById('startupGrid').innerHTML = startups.map((item, i) => {
        const country = item.countries?.name || 'Country not listed';
        const region = item.countries?.region || 'Other';
        const letter = escapeHtml((item.name || 'A').slice(0,1).toUpperCase());
        const logo = item.logo_url && /^https:\/\//i.test(item.logo_url) ? `<img src="${escapeHtml(item.logo_url)}" alt="" loading="lazy" style="width:100%;height:100%;object-fit:contain;border-radius:inherit">` : letter;
        const link = item.website_url && /^https:\/\//i.test(item.website_url) ? item.website_url : '#';
        return `<article class="startup-card" data-region="${escapeHtml(region)}">
          <div class="startup-top"><span class="company-logo">${logo}</span><span class="country">${escapeHtml(country.toUpperCase())}</span></div>
          <h3>${escapeHtml(item.name)}</h3><p>${escapeHtml(item.description || 'Verified company profile.')}</p>
          <div class="startup-tags"><span>${escapeHtml(item.organisation_type || 'Agriculture')}</span></div>
          <a href="${escapeHtml(link)}" target="_blank" rel="noopener">Official website ↗</a></article>`;
      }).join('');
    }
  } catch (error) {
    console.warn('AgriCanvas database read unavailable; showing sample content.', error);
  }
}

const regionFilter = document.getElementById('regionFilter');
regionFilter.addEventListener('change', e => {
  const value = e.target.value;
  document.querySelectorAll('.startup-card').forEach(card => {
    const region = card.dataset.region || '';
    card.classList.toggle('hidden', value !== 'all' && region !== value);
  });
});

function runSearch() {
  const q = document.getElementById('globalSearch').value.trim().toLowerCase();
  if (!q) return;
  let found = false;
  document.querySelectorAll('.industry-card,.startup-card,.scheme-list>a,.knowledge-grid article').forEach(el => {
    const match = el.innerText.toLowerCase().includes(q);
    el.classList.toggle('hidden', !match);
    if (match) found = true;
  });
  const target = document.querySelector('.industry-grid');
  if (target) target.scrollIntoView({behavior:'smooth', block:'center'});
  if (!found) alert('No matching item in the currently loaded AgriCanvas dataset. Try a broader term.');
}
document.getElementById('searchBtn').addEventListener('click', runSearch);
document.getElementById('globalSearch').addEventListener('keydown', e => { if (e.key === 'Enter') runSearch(); });

document.getElementById('ideaForm').addEventListener('submit', async e => {
  e.preventDefault();
  const form = e.target;
  const d = new FormData(form);
  const message = document.getElementById('formMessage');
  const payload = {
    submitter_name: String(d.get('name') || '').trim(),
    submitter_email: String(d.get('email') || '').trim(),
    title: String(d.get('title') || '').trim(),
    sector: String(d.get('sector') || '').trim(),
    description: String(d.get('description') || '').trim()
  };
  if (!db) {
    message.textContent = 'Database is not connected yet. Your idea has not been sent or stored. Configure config.js and Supabase first.';
    return;
  }
  message.textContent = 'Submitting for moderation…';
  const { error } = await db.from('idea_submissions').insert(payload);
  if (error) {
    console.error(error);
    message.textContent = 'Submission could not be saved. Please try again later.';
    return;
  }
  form.reset();
  message.textContent = 'Thank you. Your idea was submitted and is awaiting admin review.';
});

loadDatabaseContent();
