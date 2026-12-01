---
layout: archive
title: 站点地图 · Sitemap
permalink: /sitemap/
sitemap: false
author_profile: true
---

{% for version in site.data.navigation.languages %}
<h2 lang="{{ version.lang }}">{{ version.label }}</h2>
<ul lang="{{ version.lang }}">
  <li><a href="{{ version.url | relative_url }}">{{ version.title }}</a></li>
  {% for link in site.data.navigation.main %}
    {% if version.lang == "en" %}
      <li><a href="{{ link.url_en | default: link.url | relative_url }}">{{ link.title_en | default: link.title }}</a></li>
    {% else %}
      <li><a href="{{ link.url | relative_url }}">{{ link.title }}</a></li>
    {% endif %}
  {% endfor %}
</ul>
{% endfor %}

[XML Sitemap]({{ '/sitemap.xml' | relative_url }})
