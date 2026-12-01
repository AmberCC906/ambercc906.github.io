# 李润驰 · Runchi Li

李润驰（AmberCC）的个人主页，使用 Jekyll 构建并托管在 GitHub Pages。

[中文首页](https://ambercc906.github.io/) · [English homepage](https://ambercc906.github.io/en/)

## 维护中英文内容

`_data/locales/zh-CN.yml` 和 `_data/locales/en.yml` 分别保存两版的姓名、个人资料、正文与界面文案。同名字段对应同一段内容。章节顺序和排版在 `_layouts/profile.html`、`_layouts/resume.html` 等共享布局中维护。修改一段内容时一起更新各语言的译文，运行 `ruby scripts/check_locales.rb` 可检查缺少的字段和页面。

`_pages/` 里的语言页面用 `lang`、`translation_key` 和 `permalink` 声明语言、栏目和网址。导航、语言菜单、站点地图与搜索引擎的语言链接都从实际页面生成。原有网址和重定向继续可用。

## 增加一种语言

1. 在 `_data/navigation.yml` 的 `languages` 中登记语言代码、自称和 Open Graph locale。自右向左书写的语言可以设置 `dir: rtl`。
2. 以现有词典为底稿建立 `_data/locales/<语言代码>.yml` 并完成翻译。
3. 复制现有语言的首页、简历、博客、站点地图、404 和订阅源入口，为它们设置新的 `lang` 和 `permalink`。译本沿用相同的 `translation_key` 和布局，旧语言的 `redirect_from` 只保留在原入口。
4. 运行 `ruby scripts/check_locales.rb`。本地预览使用 `bundle install` 和 `bundle exec jekyll serve`。

博客文章放在 `_posts/`，默认中文。其他语言在文件头写明 `lang`，同一篇文章的各译本再设置相同的 `translation_key`。语言菜单优先打开对应译本，缺少译本时会标明该选项通往相应语言的首页。各语言的博客和订阅源按 `lang` 筛选，原有的 `/feed.xml` 仍可订阅全站文章。

模板示例保留在原路径。公开范围由 `_config.yml` 的 `exclude` 控制。可按需启用栏目，并将其加入导航。

主题基于 [Academic Pages](https://github.com/academicpages/academicpages.github.io) 和 [Minimal Mistakes](https://github.com/mmistakes/minimal-mistakes)。授权信息见 [LICENSE](LICENSE)。
