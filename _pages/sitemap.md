---
layout: splash
title: 站点地图
permalink: /sitemap/
sitemap: false
---

# 站点地图

{% for version in site.data.navigation.languages %}
- <a lang="{{ version.lang }}" href="{{ version.url | relative_url }}">{{ version.title }} · {{ version.label }}</a>
{% endfor %}

[XML Sitemap]({{ '/sitemap.xml' | relative_url }})
