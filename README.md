# 拾序 · Shixu

轻量原生 macOS 个人事件管理器，适合科研、学习与工作中有多项截止日期的任务。无需账号或网络服务。

- 清单页同时浏览多条事件，单条/批量添加、编辑、删除、完成/恢复。
- 高中低优先级红橙绿统一标签，可直接切换。
- 可选具体日期和 DDL 时间、筛选今日/未来7天/逾期/已完成、搜索与排序。
- 从 Apple 备忘录单向导入：勾选笔记 → 预览文字 → 非空行拆条目 → 选择初始优先级 → 导入，同来源去重。也支持粘贴文本。不会修改原笔记。
- 本地持久化。

## 安装
macOS 14+，Xcode Command Line Tools（xcode-select --install）。
\`\`\`bash
bash build.sh
open "outputs/拾序.app"
\`\`\`
当前已验证 Apple 芯片源码编译及回归；Intel 构建未实测。应用本地签名，未 Apple 公证。

## 日常使用
点击添加事件或批量添加，输入内容并选优先级、截止时间、备注；点击左侧圆圈标记完成，标题编辑，彩色标签调级，右键删除。导入时需要用户授予系统自动化权限，先获取标题和文件夹，再由用户选择读取正文；锁定/不可读笔记跳过，图片附件不导入。

数据保存在 ~/Library/Application Support/Shixu/events.json，可能含个人内容，勿上传，建议备份。无云同步或后台提醒。读数据失败时停止写入保护原文件。

## 开发
work/UI.swift 界面、Store.swift 存储、BatchEditor.swift 批量录入、Importer.swift 导入、Lines.swift 文本拆分去重、read.js JXA。test.swift 与 mock.js/result.json 为虚构测试数据。运行 \`bash test.sh\` 进行保存/更新/筛选/排序/重载/删除/重复导入测试，不读取真实备忘录。
