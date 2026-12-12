# 李润驰 · Runchi Li

[李润驰（AmberCC）的个人主页](https://ambercc906.github.io/) · [李润驰的博客](https://ambercc906.github.io/blog/)

[Runchi Li’s homepage](https://ambercc906.github.io/en/) · [Runchi Li’s blog](https://ambercc906.github.io/en/blog/) · [GitHub @AmberCC906](https://github.com/AmberCC906)

## 维护中英文内容

`_data/locales/zh-CN.yml` 和 `_data/locales/en.yml` 保存两版的姓名、正文和界面文案。关于页将个人资料集中展示，两种语言的正文和页内目录都按 `_data/navigation.yml` 的 `about_sections` 排列，小标题从各语言的 `pages.home.sections` 读取。添加条目时在各语言中使用同一个简短键，运行 `ruby scripts/check_locales.rb` 检查字段和页面是否齐全。

| 要添加的内容 | 词典位置 | 条目字段 |
| --- | --- | --- |
| 首页关注方向 | `pages.home.topics` | `title`、`detail`，可选 `icon`。键同时用作页内锚点，标题也用于人物搜索标记。 |
| 教育背景 | `pages.home.education_records` | `institution`、`degree` |
| 技能 | `pages.home.skill_records` | `name`、`detail` |
| 课程与阅读 | `pages.home.study_records` | `label`、`title`、`detail` |

`_pages/` 里的语言页面用 `lang`、`translation_key` 和 `permalink` 声明语言、栏目和网址。新增普通栏目可直接使用 `layout: site-page`，用 `title` 填标题，在 Markdown 正文中写内容。要在主导航展示，可将栏目键加入 `_data/navigation.yml` 并在每种语言的 `nav` 中填写名称。语言菜单和搜索标记在同一类内容中匹配译本。

作者账号写在 `_config.yml` 的 `author` 或 `_data/authors.yml` 的客座作者条目中。平台的顺序、链接和图标集中在 `_data/profile_links.yml`。新增平台可用 `url` 中的 `{value}` 代入账号，也可以直接使用作者填写的完整链接。

搜索摘要使用各语言公开的“关于我”、文章摘要或正文摘录。发布成功后，Notify IndexNow 比较本站地图所列页面与上一次成功提交的快照，通知参与协议的搜索引擎哪些网址已新增、修改或移除。快照缓存过期时重新提交当前站点地图中的页面。验证文件位于站点根目录。提交结果可在 GitHub Actions 中查看。

## 增加一种语言

1. 在 `_data/navigation.yml` 的 `languages` 中登记语言代码、自称和 Open Graph locale。自右向左书写的语言可以设置 `dir: rtl`。
2. 以现有词典为底稿建立 `_data/locales/<语言代码>.yml` 并完成翻译。
3. 复制现有语言的首页、博客、站点地图、404 和订阅源入口，为它们设置新的 `lang` 和 `permalink`。译本沿用相同的 `translation_key` 和布局，旧语言的 `redirect_from` 只保留在原入口。
4. 运行 `ruby scripts/check_locales.rb`。本地预览使用 `bundle install` 和 `bundle exec jekyll serve`。运行 `bundle exec jekyll build` 后可用 `bundle exec ruby scripts/check_rendered_site.rb _site` 核对实际生成的导航、语言链接和人物搜索标记。

博客文章放在 `_posts/`，默认中文。其他语言在文件头写明 `lang`，同一篇文章的各译本再设置相同的 `translation_key`。各语言的文章列表和订阅源每篇收录一次，优先展示当前语言的译本，缺少译本时链接到原文。列表会标出原文的语言。文章页的语言菜单优先直达译本。缺少译本时，以原文固定地址加 `?ui=界面语言` 打开，保留所选语言的导航、文章工具和返回列表入口。

### 发布博客文章

在 `_posts/YYYY-MM-DD-short-title.md` 中写 Markdown。发布日取自文件名，默认使用中文和「杂谈」分类。最小文件头如下：

```yaml
---
title: 文章标题
description: 在文章列表和分享预览中显示的一句话摘要。
tags: [随笔]
---
```

可选字段有 `pinned: true`（置顶）、`last_modified_at: YYYY-MM-DD`（实际修订日期）、`header.image` 与 `header.image_description`（封面与替代文字）。插图可以直接用 Markdown，可通过 Kramdown 属性添加 `{:loading="lazy" width="..." height="..."}`。默认文章网址为 `/blog/年/月/文件名短标题/`。调整标签或 `blog_category` 不会改变链接。改动文件名或日期时用 `permalink` 保留旧地址。英文译文设置 `lang: en`、自己的固定地址（如 `/en/blog/my-essay/`）以及与原文一致的 `translation_key`。在原稿中设置 `original: true`，让所有译本沿用原稿的归档日期、分类、置顶状态和浏览量。已有文章未标记原稿时，以最早发布的版本为准，同日优先站点默认语言。

增加分类时，在各语言的 `pages.blog.categories` 添加相同的分类键，再在文章中用 `blog_category` 指定。各语言共用默认语言博客目录下的 `search.json`，新增语言无需另建索引。保留旧地址供以前的页面使用。搜索在输入关键词后加载索引，涵盖原文与译本的标题、标签和正文，结果链接到当前界面优先展示的版本。可在各语言的 `pages.blog.language_names` 设置正文语言的显示名称。

文章页在标签页可见后请求一次不蒜子的单页 PV 计数，所有译本统一按原稿的固定网址计数。刷新也计入浏览次数。列表、预览副本和故障状态不会显示代填数字。无需账号或密钥。

公式页会自动加载 MathJax。通过脚本动态插入公式的页面可在文件头设置 `mathjax: true`。常用页面采用轻量样式，博客文章按内容加载代码高亮和数学排版，学术模板的集合继续使用完整主题。

模板示例保留在原路径。公开范围由 `_config.yml` 的 `exclude` 控制。可按需启用栏目，并将其加入导航。

动态、论文、科研经历、项目、社会服务和荣誉保存在 `_data/about_entries.yml`。每条提供 `title`，可选 `detail` 和 `url`。动态与论文常设，其余栏目在有公开条目时自动出现在正文与目录。中英文使用相同锚点，例如 `/#publications` 和 `/en/#publications`。旧简历地址会转至对应语言的关于页。

## 修改模板与检查发布结果

- 改顶栏、配色和页脚时，编辑 `_sass/layout/_site-shell.scss`。首页、列表和正文分别从 `assets/css/profile.scss`、`blog-archive.scss`、`blog-reader.scss` 编译。页面资源由 `_includes/page-assets.html` 选择。保留 `blog.scss` 供旧页面使用。
- `_includes/blog-catalog.html` 按作品整理原稿，`blog-original.html` 处理译本归属，`blog-work.html` 选择读者语言。列表、相邻文章、搜索索引与订阅源共用这套规则。文章作者、分类和日期由 `post-details.html` 提供给网页元数据、JSON-LD 和 Atom。日常发文只需编辑 `_posts/`。
- 首页的身份信息放在主内容区，其他页面将它作为侧栏。博客列表每条摘要独立成节，文章标题由绝对链接包住。保留 `a[rel~="bookmark"] > h3` 结构，方便阅读器保留链接。搜索按需获取正文，索引超时后仍可匹配标题、摘要和标签。
- 根目录的 `llms.txt` 随构建生成纯文本目录，直接读取公开简介、账号、各语言页面和文章地址。每个版本按正文语言列出一次，切换界面的查询参数不进入目录。

在项目根目录运行以下检查。最后一项会在临时目录中生成带译本和无译本的样例，覆盖访客署名、文章跳转、搜索和订阅源。

```sh
bundle exec ruby scripts/check_locales.rb
bundle exec jekyll build
bundle exec ruby scripts/check_rendered_site.rb _site
bundle exec ruby scripts/check_blog.rb
```

如果改动首页或文章列表的 HTML 结构，还可以在独立 Python 环境运行正文提取测试。它只读取本地构建文件，检查姓名、账号和文章链接的保留情况。Readability 可能只保留长列表中的部分条目，因此脚本单独报告两款工具的提取数量。

```sh
python -m pip install trafilatura==2.4.0 readability-lxml==0.9
python scripts/check_readers.py _site
```

主题基于 [Academic Pages](https://github.com/academicpages/academicpages.github.io) 和 [Minimal Mistakes](https://github.com/mmistakes/minimal-mistakes)。授权信息见 [LICENSE](LICENSE)。
