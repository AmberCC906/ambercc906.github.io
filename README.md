# 李润驰 · Runchi Li

我是李润驰（Runchi Li），网名 AmberCC，在山东科技大学读安全工程本科，方向是矿业安全。

I’m Runchi Li (李润驰, AmberCC), a safety engineering undergraduate at Shandong University of Science and Technology with a focus on mine safety.

[李润驰的个人主页](https://ambercc906.github.io/) · [Runchi Li’s homepage](https://ambercc906.github.io/en/) · [GitHub · AmberCC906](https://github.com/AmberCC906)

## 维护中英文内容

`_data/locales/zh-CN.yml` 和 `_data/locales/en.yml` 分别保存两版的姓名、个人资料、正文与界面文案。同名字段对应同一段内容。章节顺序和排版在 `_layouts/profile.html`、`_layouts/resume.html` 等共享布局中维护。修改一段内容时一起更新各语言的译文，运行 `ruby scripts/check_locales.rb` 可检查缺少的字段和页面。

`_pages/` 里的语言页面用 `lang`、`translation_key` 和 `permalink` 声明语言、栏目和网址。导航、语言菜单、站点地图与搜索引擎的语言链接都从实际页面生成。原有网址和重定向继续可用。

站点根目录的 `6177b8e748c1cca91cd92d67fc5edf36.txt` 是 IndexNow 公开验证文件，供参与协议的搜索引擎核验网址更新通知。

## 增加一种语言

1. 在 `_data/navigation.yml` 的 `languages` 中登记语言代码、自称和 Open Graph locale。自右向左书写的语言可以设置 `dir: rtl`。
2. 以现有词典为底稿建立 `_data/locales/<语言代码>.yml` 并完成翻译。
3. 复制现有语言的首页、简历、博客、站点地图、404 和订阅源入口，为它们设置新的 `lang` 和 `permalink`。译本沿用相同的 `translation_key` 和布局，旧语言的 `redirect_from` 只保留在原入口。
4. 运行 `ruby scripts/check_locales.rb`。本地预览使用 `bundle install` 和 `bundle exec jekyll serve`。

博客文章放在 `_posts/`，默认中文。其他语言在文件头写明 `lang`，同一篇文章的各译本再设置相同的 `translation_key`。语言菜单优先打开对应译本，缺少译本时会标明该选项通往相应语言的首页。各语言的博客和订阅源按 `lang` 筛选，原有的 `/feed.xml` 仍可订阅全站文章。

模板示例保留在原路径。公开范围由 `_config.yml` 的 `exclude` 控制。可按需启用栏目，并将其加入导航。

简历的科研经历、项目与作品、校园与社会服务、荣誉与竞赛在 `_data/cv_sections.yml` 中维护。按栏目和语言添加条目，每条填写 `title`，可选填 `detail`。有内容的栏目会出现在对应语言的简历正文，其余名称列在页末的预留栏目中。

主题基于 [Academic Pages](https://github.com/academicpages/academicpages.github.io) 和 [Minimal Mistakes](https://github.com/mmistakes/minimal-mistakes)。授权信息见 [LICENSE](LICENSE)。
