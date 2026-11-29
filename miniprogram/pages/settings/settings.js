// pages/settings/settings.js —— 全局设置中心（首页左上角齿轮）
// 四模块今日方案 + Hy4 教练（每日一次）+ API 配置 + 教材 / 版本信息。

const NAV = require('../common/nav-bar.js');

const DEFAULT_BASE = 'https://tokenhub.tencentmaas.com/v1';
const DEFAULT_MODEL = 'hy4-flash';
const BASE_KEY = 'coach_base_url_v2';
const MODEL_KEY = 'coach_model_v2';
const TOKEN_KEY = 'coach_api_key_v2';
const COACH_KEY = 'coach_daily_record_mp_v1';

function dayString() {
  const d = new Date();
  const p = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${p(d.getMonth() + 1)}-${p(d.getDate())}`;
}

const SYSTEM_PROMPT = `你是「BELLA 助手」的背诵教练，服务一名初二学生，同时学法语（En Avant / 简明法语）、生物、化学四个模块。
每次收到四模块体检数据。任务：复核方案是否合理，用 3~4 句中文说明今天四个模块各怎么排、先背哪个、怎么防止再断更。
要求具体可执行，不要空话套话，不要输出标题、列表符号、markdown 或 JSON，只输出一段正文，总字数不超过 160 字。`;

Page({
  data: Object.assign(NAV.navMetrics(), {
    navTitle: '设置 · 今日方案',
    modules: [],
    date: '',
    totalDue: 0,
    totalGraduated: 0,
    streak: 1,
    gapDays: 0,
    headline: '',
    coachText: '',
    coachLoading: false,
    coachError: '',
    baseURL: DEFAULT_BASE,
    model: DEFAULT_MODEL,
    token: '',
    editingAPI: false,
    version: 'v0.8.3'
  }),

  onLoad() {
    this.setData({
      baseURL: wx.getStorageSync(BASE_KEY) || DEFAULT_BASE,
      model: wx.getStorageSync(MODEL_KEY) || DEFAULT_MODEL,
      token: wx.getStorageSync(TOKEN_KEY) || ''
    });
    this.loadSnapshot();
    this.loadCoach(false);
  },

  onShow() {
    this.loadSnapshot();
  },

  // 首页 refresh() 已算好四模块快照，设置页直接复用，口径完全一致
  loadSnapshot() {
    const s = getApp().globalData.homeSnapshot || {};
    const modules = s.modules || [];
    const totalDue = modules.reduce((sum, m) => sum + (m.due || 0), 0);
    const totalGraduated = modules.reduce((sum, m) => sum + (m.graduated || 0), 0);
    const headline = totalDue === 0
      ? '今天没有到期卡片，按计划推进新卡即可'
      : `先清 ${totalDue} 张到期，再按当日额度背新卡`;
    this.setData({
      modules,
      date: dayString(),
      totalDue,
      totalGraduated,
      streak: s.streak || 1,
      gapDays: s.gapDays || 0,
      headline
    });
  },

  loadCoach(force) {
    const cached = wx.getStorageSync(COACH_KEY) || null;
    const today = dayString();
    if (!force && cached && cached.date === today) {
      this.setData({ coachText: cached.text || '', coachError: '' });
      return;
    }
    this.analyze();
  },

  analyze() {
    const token = this.data.token.trim();
    if (!token) {
      this.setData({ coachError: '请先在下方填写 AI API Token', coachText: '' });
      return;
    }
    const lines = this.data.modules.map((m) =>
      `${m.name}：共 ${m.total}，已学 ${m.studied}，固化 ${m.graduated}，到期 ${m.due}`);
    const user = [
      `日期：${dayString()}`,
      `距上次打开：${this.data.gapDays} 天，连续学习：${this.data.streak} 天`,
      ...lines,
      `四模块合计到期 ${this.data.totalDue} 条，已固化 ${this.data.totalGraduated} 条`,
      `本地方案：${this.data.headline}`
    ].join('\n');
    const url = (this.data.baseURL || DEFAULT_BASE).replace(/\/+$/, '') + '/chat/completions';

    this.setData({ coachLoading: true, coachError: '', coachText: '' });
    wx.request({
      url,
      method: 'POST',
      header: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
      data: {
        model: this.data.model || DEFAULT_MODEL,
        messages: [
          { role: 'system', content: SYSTEM_PROMPT },
          { role: 'user', content: user }
        ],
        temperature: 0.4,
        max_tokens: 1200,
        thinking: { type: 'disabled' }
      },
      timeout: 60000,
      success: (res) => {
        const choice = (res.data && res.data.choices && res.data.choices[0]) || {};
        const text = (choice.message && choice.message.content || '').trim();
        if (!text) {
          this.setData({ coachError: '模型没返回正文，请点「重新分析」重试' });
          return;
        }
        wx.setStorageSync(COACH_KEY, { date: dayString(), text });
        this.setData({ coachText: text });
      },
      fail: (err) => {
        this.setData({ coachError: '分析失败：' + (err.errMsg || '网络错误') });
      },
      complete: () => this.setData({ coachLoading: false })
    });
  },

  onToggleAPI() {
    this.setData({ editingAPI: !this.data.editingAPI });
  },

  onFieldInput(e) {
    this.setData({ [e.currentTarget.dataset.field]: e.detail.value });
  },

  onSaveAPI() {
    wx.setStorageSync(BASE_KEY, this.data.baseURL.trim() || DEFAULT_BASE);
    wx.setStorageSync(MODEL_KEY, this.data.model.trim() || DEFAULT_MODEL);
    wx.setStorageSync(TOKEN_KEY, this.data.token.trim());
    this.setData({ baseURL: this.data.baseURL.trim() || DEFAULT_BASE,
                   model: this.data.model.trim() || DEFAULT_MODEL,
                   token: this.data.token.trim(), editingAPI: false });
    wx.showToast({ title: '已保存', icon: 'success' });
  },

  onNavHome() {
    wx.navigateBack();
  }
});
