# 李润驰 · Runchi Li

李润驰（AmberCC）的个人主页，使用 Jekyll 构建并托管在 GitHub Pages。

[中文首页](https://ambercc906.github.io/) · [English homepage](https://ambercc906.github.io/en/)

首页沿用 Academic Pages 的个人资料侧栏。中英文简介在 `_pages/about.md` 和 `_pages/about-en.md`，公开简历在 `_pages/resume.md` 和 `_pages/resume-en.md`。博客按语言列出 `_posts/` 中已发布的文章，默认中文，英文文章在文件头写 `lang: en`。

模板原有的示例论文、项目、讲座、附件和页面保留在原路径，由 `_config.yml` 的 `exclude` 控制是否生成到网站。日后要开放某个栏目，可从排除列表移出对应的栏目首页，再在 `_data/navigation.yml` 中加入入口。新内容使用自己的文件名即可。

本地预览可运行 `bundle install` 和 `bundle exec jekyll serve`。

主题基于 [Academic Pages](https://github.com/academicpages/academicpages.github.io) 和 [Minimal Mistakes](https://github.com/mmistakes/minimal-mistakes)。授权信息见 [LICENSE](LICENSE)。
