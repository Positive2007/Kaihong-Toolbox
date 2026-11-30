import promptAction from '@ohos.promptAction';
import { pasteboard } from '@kit.BasicServicesKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  ToolDef, ToolOption, ToolCategory, categoryName, categoryIcon,
  allTools, optText, optNumber, optSelect, optToggle
} from '../model/ToolDefs';
import { executeTool } from '../utils/ToolExecutor';

@Entry
@Component
struct Index {
  // ---------- 状态 ----------
  @State currentCategory: ToolCategory = ToolCategory.Text;
  @State tools: ToolDef[] = [];
  @State currentTool: ToolDef | null = null;
  @State searchText: string = '';
  @State searchVisible: boolean = false;

  // 工作区
  @State inputText: string = '';
  @State outputText: string = '';
  @State optionValues: Map<string, string> = new Map<string, string>();
  @State busy: boolean = false;

  // 收藏的常用工具 id
  @State favorites: string[] = ['base64', 'json', 'timestamp', 'hash', 'uuid'];
  @State showFavoritesOnly: boolean = false;

  private allToolList: ToolDef[] = allTools();

  aboutToAppear(): void {
    this.tools = this.filterTools();
  }

  /** 按分类 + 搜索 + 收藏过滤工具 */
  filterTools(): ToolDef[] {
    let list: ToolDef[] = this.allToolList;
    if (this.showFavoritesOnly) {
      list = list.filter((t: ToolDef) => this.favorites.indexOf(t.id) >= 0);
    } else {
      list = list.filter((t: ToolDef) => t.category === this.currentCategory);
    }
    const kw: string = this.searchText.trim().toLowerCase();
    if (kw.length > 0) {
      list = list.filter((t: ToolDef) =>
        t.name.toLowerCase().indexOf(kw) >= 0 || t.desc.toLowerCase().indexOf(kw) >= 0);
    }
    return list;
  }

  /** 刷新工具列表 */
  refreshTools(): void {
    this.tools = this.filterTools();
  }

  /** 选择工具：初始化选项默认值 */
  selectTool(tool: ToolDef): void {
    this.currentTool = tool;
    this.inputText = '';
    this.outputText = '';
    const m: Map<string, string> = new Map<string, string>();
    for (const opt of tool.options) {
      m.set(opt.key, opt.defaultValue);
    }
    this.optionValues = m;
  }

  /** 设置某个选项值（整体替换 Map 触发刷新） */
  setOption(key: string, value: string): void {
    const m: Map<string, string> = new Map<string, string>(this.optionValues);
    m.set(key, value);
    this.optionValues = m;
  }

  /** 执行当前工具 */
  async runTool(): Promise<void> {
    const tool: ToolDef | null = this.currentTool;
    if (tool === null) {
      this.toast('请先从左侧选择一个工具');
      return;
    }
    if (tool.needInput && this.inputText.length === 0) {
      this.toast('请输入内容');
      return;
    }
    this.busy = true;
    try {
      const result: string = await executeTool(tool, this.inputText, this.optionValues);
      this.outputText = result;
    } catch (e) {
      const err: BusinessError = e as BusinessError;
      this.outputText = `执行失败：${err.message ?? JSON.stringify(e)}`;
    }
    this.busy = false;
  }

  /** 复制结果到剪贴板 */
  copyOutput(): void {
    if (this.outputText.length === 0) {
      this.toast('暂无可复制的内容');
      return;
    }
    try {
      const data: pasteboard.PasteData = pasteboard.createData(
        pasteboard.MIMETYPE_TEXT_PLAIN, this.outputText);
      pasteboard.getSystemPasteboard().setDataSync(data);
      this.toast('已复制到剪贴板');
    } catch (e) {
      this.toast('复制失败，请手动选中文本复制');
    }
  }

  /** 清空输入和输出 */
  clearAll(): void {
    this.inputText = '';
    this.outputText = '';
  }

  /** 把输出作为输入（链式处理） */
  swapToInput(): void {
    if (this.outputText.length === 0) {
      this.toast('暂无输出内容');
      return;
    }
    this.inputText = this.outputText;
    this.outputText = '';
  }

  /** 切换收藏 */
  toggleFavorite(tool: ToolDef): void {
    const arr: string[] = this.favorites.slice();
    const i: number = arr.indexOf(tool.id);
    if (i >= 0) {
      arr.splice(i, 1);
      this.toast('已取消常用');
    } else {
      arr.push(tool.id);
      this.toast('已加入常用');
    }
    this.favorites = arr;
    if (this.showFavoritesOnly) {
      this.refreshTools();
    }
  }

  isFavorite(tool: ToolDef): boolean {
    return this.favorites.indexOf(tool.id) >= 0;
  }

  toast(msg: string): void {
    promptAction.showToast({ message: msg, duration: 1800 });
  }

  /** 切换分类 */
  switchCategory(cat: ToolCategory): void {
    this.showFavoritesOnly = false;
    this.currentCategory = cat;
    this.currentTool = null;
    this.outputText = '';
    this.refreshTools();
  }

  /** 切换搜索栏 */
  toggleSearch(): void {
    this.searchVisible = !this.searchVisible;
    if (!this.searchVisible) {
      this.searchText = '';
      this.refreshTools();
    }
  }

  // ==================== UI ====================
  build() {
    Column() {
      // 顶部标题栏
      this.TitleBarBuilder()

      Row() {
        // 左侧分类 + 工具列表
        this.SidebarBuilder()
        // 右侧工作区
        this.WorkspaceBuilder()
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6F8')
  }

  @Builder
  TitleBarBuilder() {
    Row() {
      Text('开鸿工具箱')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1A1A1A')
      Text('纯本地 · 零权限 · 离线可用')
        .fontSize(12)
        .fontColor('#888888')
        .margin({ left: 12 })

      Blank()

      Button(this.searchVisible ? '✕ 关闭搜索' : '🔍 搜索工具', { type: ButtonType.Normal })
        .height(30)
        .fontSize(12)
        .padding({ left: 10, right: 10 })
        .borderRadius(6)
        .backgroundColor(this.searchVisible ? '#D6E4FF' : '#FFFFFF')
        .fontColor(this.searchVisible ? '#2F54EB' : '#555555')
        .onClick(() => this.toggleSearch())
    }
    .width('100%')
    .height(50)
    .padding({ left: 16, right: 16 })
    .backgroundColor('#FFFFFF')
    .border({ width: { bottom: 1 }, color: '#E5E5E5' })
  }

  @Builder
  SidebarBuilder() {
    Column() {
      // 搜索框
      if (this.searchVisible) {
        TextInput({ text: this.searchText, placeholder: '搜索工具名称或功能…' })
          .height(34)
          .fontSize(13)
          .margin({ bottom: 8 })
          .backgroundColor('#FFFFFF')
          .borderRadius(6)
          .onChange((value: string) => {
            this.searchText = value;
            this.refreshTools();
          })
      }

      // 分类按钮
      Row() {
        ForEach([
          ToolCategory.Text, ToolCategory.Encode, ToolCategory.Convert,
          ToolCategory.Generate, ToolCategory.Dev
        ], (cat: ToolCategory) => {
          Button(categoryName(cat), { type: ButtonType.Normal })
            .fontSize(12)
            .height(30)
            .layoutWeight(1)
            .padding(0)
            .margin({ right: 4 })
            .borderRadius(6)
            .backgroundColor(!this.showFavoritesOnly && this.currentCategory === cat ? '#2F54EB' : '#FFFFFF')
            .fontColor(!this.showFavoritesOnly && this.currentCategory === cat ? '#FFFFFF' : '#555555')
            .onClick(() => this.switchCategory(cat))
        }, (cat: ToolCategory) => cat.toString())
      }
      .width('100%')
      .margin({ bottom: 6 })

      // 常用工具开关
      Button(this.showFavoritesOnly ? '★ 仅看常用' : '☆ 我的常用', { type: ButtonType.Normal })
        .width('100%')
        .height(30)
        .fontSize(12)
        .borderRadius(6)
        .margin({ bottom: 8 })
        .backgroundColor(this.showFavoritesOnly ? '#FFF4C0' : '#FFFFFF')
        .fontColor(this.showFavoritesOnly ? '#B8860B' : '#666666')
        .onClick(() => {
          this.showFavoritesOnly = !this.showFavoritesOnly;
          this.currentTool = null;
          this.refreshTools();
        })

      Text(`${categoryName(this.currentCategory)} · ${this.tools.length} 个工具`)
        .fontSize(11)
        .fontColor('#999999')
        .width('100%')
        .margin({ bottom: 6 })

      // 工具列表
      List({ space: 4 }) {
        ForEach(this.tools, (tool: ToolDef) => {
          ListItem() {
            Row() {
              Column() {
                Text(categoryIcon(tool.category))
                  .fontSize(14)
                  .fontColor(this.currentTool?.id === tool.id ? '#FFFFFF' : '#2F54EB')
                  .fontWeight(FontWeight.Medium)
              }
              .width(28)
              .height(28)
              .borderRadius(6)
              .backgroundColor(this.currentTool?.id === tool.id ? '#2F54EB' : '#EEF2FF')
              .justifyContent(FlexAlign.Center)

              Column() {
                Text(tool.name)
                  .fontSize(13)
                  .fontColor(this.currentTool?.id === tool.id ? '#2F54EB' : '#222222')
                  .fontWeight(this.currentTool?.id === tool.id ? FontWeight.Medium : FontWeight.Normal)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(tool.desc)
                  .fontSize(10)
                  .fontColor('#999999')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .margin({ left: 8 })
              .alignItems(HorizontalAlign.Start)

              Text(this.isFavorite(tool) ? '★' : '☆')
                .fontSize(14)
                .fontColor(this.isFavorite(tool) ? '#F5A623' : '#CCCCCC')
                .width(20)
                .onClick(() => this.toggleFavorite(tool))
            }
            .width('100%')
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .borderRadius(8)
            .backgroundColor(this.currentTool?.id === tool.id ? '#EEF2FF' :
              (this.isFavorite(tool) ? '#FFFDF5' : '#FFFFFF'))
          }
          .onClick(() => this.selectTool(tool))
        }, (tool: ToolDef) => tool.id)
      }
      .width('100%')
      .layoutWeight(1)
      .borderRadius(8)
    }
    .width(230)
    .height('100%')
    .padding({ left: 10, right: 10, top: 12, bottom: 12 })
    .backgroundColor('#FFFFFF')
    .border({ width: { right: 1 }, color: '#E5E5E5' })
  }

  @Builder
  WorkspaceBuilder() {
    Column() {
      if (this.currentTool === null) {
        // 空状态：欢迎页
        Column() {
          Text('🧰')
            .fontSize(56)
          Text('开鸿本地工具箱')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1A1A1A')
            .margin({ top: 12 })
          Text(`${this.allToolList.length} 个实用小工具，全部在本地运行`)
            .fontSize(14)
            .fontColor('#666666')
            .margin({ top: 8 })
          Text('不联网 · 不上传 · 不需要任何系统权限')
            .fontSize(13)
            .fontColor('#2F54EB')
            .margin({ top: 4 })
          Text('← 从左侧选择一个工具开始')
            .fontSize(13)
            .fontColor('#999999')
            .margin({ top: 28 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 工作区
        Column() {
          // 工具标题
          Row() {
            Text(this.currentTool.name)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1A1A1A')
            Text(this.currentTool.desc)
              .fontSize(12)
              .fontColor('#888888')
              .margin({ left: 10 })
            Blank()
            Text(this.isFavorite(this.currentTool) ? '★ 已常用' : '☆ 加常用')
              .fontSize(12)
              .fontColor(this.isFavorite(this.currentTool) ? '#F5A623' : '#999999')
              .onClick(() => this.toggleFavorite(this.currentTool as ToolDef))
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 选项区
          if (this.currentTool.options.length > 0) {
            Column() {
              ForEach(this.currentTool.options, (opt: ToolOption) => {
                this.OptionBuilder(opt)
              }, (opt: ToolOption) => opt.key)
            }
            .width('100%')
            .padding(12)
            .margin({ bottom: 10 })
            .borderRadius(8)
            .backgroundColor('#FFFFFF')
            .alignItems(HorizontalAlign.Start)
          }

          // 输入区
          if (this.currentTool.needInput) {
            Text(this.currentTool.inputLabel)
              .fontSize(13)
              .fontColor('#555555')
              .margin({ bottom: 6 })
            TextArea({ text: this.inputText, placeholder: this.currentTool.inputPlaceholder })
              .fontSize(13)
              .width('100%')
              .height(this.currentTool.multiline ? '32%' : 44)
              .padding(10)
              .backgroundColor('#FFFFFF')
              .borderRadius(8)
              .border({ width: 1, color: '#DDDDDD' })
              .onChange((value: string) => { this.inputText = value; })
              .margin({ bottom: 10 })
          }

          // 操作按钮
          Row() {
            Button(this.busy ? '处理中…' : '▶ 执行', { type: ButtonType.Normal })
              .height(36)
              .fontSize(14)
              .fontColor('#FFFFFF')
              .backgroundColor(this.busy ? '#A0A0A0' : '#2F54EB')
              .borderRadius(6)
              .padding({ left: 20, right: 20 })
              .enabled(!this.busy)
              .onClick(() => this.runTool())

            Button('📋 复制结果', { type: ButtonType.Normal })
              .height(36)
              .fontSize(13)
              .backgroundColor('#FFFFFF')
              .fontColor('#2F54EB')
              .borderRadius(6)
              .margin({ left: 8 })
              .onClick(() => this.copyOutput())

            Button('⇅ 结果转输入', { type: ButtonType.Normal })
              .height(36)
              .fontSize(13)
              .backgroundColor('#FFFFFF')
              .fontColor('#666666')
              .borderRadius(6)
              .margin({ left: 8 })
              .onClick(() => this.swapToInput())

            Blank()

            Button('清空', { type: ButtonType.Normal })
              .height(36)
              .fontSize(13)
              .backgroundColor('#FFFFFF')
              .fontColor('#999999')
              .borderRadius(6)
              .onClick(() => this.clearAll())
          }
          .width('100%')
          .margin({ bottom: 12 })

          // 输出区
          Row() {
            Text(this.currentTool.outputLabel)
              .fontSize(13)
              .fontColor('#555555')
            Blank()
            Text(`${Array.from(this.outputText).length} 字符`)
              .fontSize(11)
              .fontColor('#AAAAAA')
          }
          .width('100%')
          .margin({ bottom: 6 })

          TextArea({ text: this.outputText, placeholder: '结果将显示在这里…' })
            .fontSize(13)
            .fontFamily('monospace')
            .width('100%')
            .layoutWeight(1)
            .padding(10)
            .backgroundColor('#F8F9FA')
            .borderRadius(8)
            .border({ width: 1, color: '#E5E5E5' })
            .onChange((value: string) => { this.outputText = value; })
        }
        .width('100%')
        .height('100%')
        .padding(16)
        .backgroundColor('#F5F6F8')
        .borderRadius(8)
      }
    }
    .width('100%')
    .height('100%')
    .padding(12)
    .layoutWeight(1)
  }

  /** 渲染单个选项控件 */
  @Builder
  OptionBuilder(opt: ToolOption) {
    Row() {
      Text(opt.label)
        .fontSize(12)
        .fontColor('#666666')
        .width(90)

      if (opt.kind === 'select') {
        Select(optionsFrom(opt.choices))
          .value(this.optionValues.get(opt.key) ?? opt.defaultValue)
          .font({ size: 12 })
          .selectedOptionBgColor('#2F54EB')
          .height(32)
          .layoutWeight(1)
          .onSelect((index: number, value: string) => {
            this.setOption(opt.key, opt.choices[index]);
          })
      } else if (opt.kind === 'number') {
        TextInput({ text: this.optionValues.get(opt.key) ?? opt.defaultValue,
          placeholder: opt.label })
          .fontSize(12)
          .height(32)
          .layoutWeight(1)
          .backgroundColor('#F8F9FA')
          .borderRadius(6)
          .type(InputType.Number)
          .onChange((value: string) => this.setOption(opt.key, value))
      } else if (opt.kind === 'toggle') {
        Toggle({ type: ToggleType.Switch,
          isOn: (this.optionValues.get(opt.key) ?? opt.defaultValue) === 'true' })
          .selectedColor('#2F54EB')
          .height(24)
          .onChange((isOn: boolean) => this.setOption(opt.key, isOn ? 'true' : 'false'))
        Text((this.optionValues.get(opt.key) ?? opt.defaultValue) === 'true' ? '开' : '关')
          .fontSize(12)
          .fontColor('#888888')
          .margin({ left: 8 })
      } else {
        TextInput({ text: this.optionValues.get(opt.key) ?? opt.defaultValue,
          placeholder: opt.label })
          .fontSize(12)
          .height(32)
          .layoutWeight(1)
          .backgroundColor('#F8F9FA')
          .borderRadius(6)
          .onChange((value: string) => this.setOption(opt.key, value))
      }
    }
    .width('100%')
    .height(40)
  }
}

/** 把字符串数组转成 Select 需要的 SelectOption[] */
function optionsFrom(choices: string[]): SelectOption[] {
  const opts: SelectOption[] = [];
  for (const c of choices) {
    opts.push({ value: c });
  }
  return opts;
}
