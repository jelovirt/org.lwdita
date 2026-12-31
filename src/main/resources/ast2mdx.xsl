<?xml version="1.0" encoding="UTF-8" ?>
<xsl:stylesheet version="2.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:ast="com.elovirta.dita.markdown"
                xmlns:js="js"
                exclude-result-prefixes="xs ast js">

  <xsl:template match="component" mode="ast">
    <xsl:param name="indent" tunnel="yes" as="xs:string" select="''"/>
    <!-- The first block of a list item starts on the marker line and gets an empty indent -->
    <xsl:variable name="content-indent" as="xs:string"
                  select="if ((parent::li or parent::dd) and empty(preceding-sibling::*))
                          then ast:list-indent(.)
                          else $indent"/>
    <xsl:value-of select="$indent"/>
    <xsl:call-template name="component-start-tag"/>
    <xsl:value-of select="$linefeed"/>
    <xsl:value-of select="$linefeed"/>
    <xsl:apply-templates select="node() except prop" mode="#current">
      <xsl:with-param name="indent" tunnel="yes" select="$content-indent"/>
    </xsl:apply-templates>
    <xsl:value-of select="$content-indent"/>
    <xsl:call-template name="component-end-tag"/>
    <xsl:value-of select="$linefeed"/>
    <xsl:value-of select="$linefeed"/>
  </xsl:template>

  <!-- Prefix empty lines too, otherwise they end the block quote inside the component -->
  <xsl:template match="blockquote[component]" mode="ast">
    <xsl:param name="indent" tunnel="yes" as="xs:string" select="''"/>
    <xsl:param name="prefix" tunnel="yes" as="xs:string?" select="()"/>
    <xsl:variable name="contents" as="xs:string">
      <xsl:value-of>
        <xsl:apply-templates mode="#current">
          <xsl:with-param name="indent" tunnel="yes" select="''"/>
          <xsl:with-param name="prefix" tunnel="yes" select="()"/>
        </xsl:apply-templates>
      </xsl:value-of>
    </xsl:variable>
    <xsl:for-each select="tokenize(replace($contents, '\n+$', ''), '\n')">
      <xsl:value-of select="concat($indent, $prefix, '> ', .)"/>
      <xsl:value-of select="$linefeed"/>
    </xsl:for-each>
    <xsl:value-of select="$linefeed"/>
  </xsl:template>

  <xsl:template match="component[@inline = 'true']" mode="ast" priority="10">
    <xsl:call-template name="component-start-tag"/>
    <xsl:apply-templates select="node() except prop" mode="#current"/>
    <xsl:call-template name="component-end-tag"/>
  </xsl:template>

  <xsl:template name="component-start-tag">
    <xsl:text>&lt;</xsl:text>
    <xsl:value-of select="@name"/>
    <xsl:for-each select="prop">
      <xsl:text> </xsl:text>
      <xsl:value-of select="@name"/>
      <xsl:text>=</xsl:text>
      <xsl:choose>
        <xsl:when test="@value">
          <xsl:text>"</xsl:text>
          <xsl:value-of select="replace(replace(@value, '&amp;', '&amp;amp;'), '&quot;', '&amp;quot;')"/>
          <xsl:text>"</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>{</xsl:text>
          <xsl:apply-templates select="js:*" mode="ast"/>
          <xsl:text>}</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&gt;</xsl:text>
  </xsl:template>

  <xsl:template name="component-end-tag">
    <xsl:text>&lt;/</xsl:text>
    <xsl:value-of select="@name"/>
    <xsl:text>&gt;</xsl:text>
  </xsl:template>

  <!-- Indent of content in the closest list item. Table cells reset the indent. -->
  <xsl:function name="ast:list-indent" as="xs:string">
    <xsl:param name="node" as="element()"/>
    <xsl:variable name="items" as="element()*"
                  select="$node/(ancestor::li | ancestor::dd) except $node/ancestor::tablecell/ancestor::*"/>
    <xsl:sequence select="string-join(for $item in $items return $default-indent, '')"/>
  </xsl:function>

  <xsl:template match="js:array" mode="ast">
    <xsl:text>[</xsl:text>
    <xsl:for-each select="js:*">
      <xsl:if test="position() ne 1">, </xsl:if>
      <xsl:apply-templates select="." mode="#current"/>
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="js:string" mode="ast">
    <xsl:text>"</xsl:text>
    <xsl:value-of select="."/>
    <xsl:text>"</xsl:text>
  </xsl:template>

  <xsl:template match="js:boolean | js:number" mode="ast">
    <xsl:value-of select="."/>
  </xsl:template>

  <xsl:template match="prop" mode="ast"/>

  <!-- Only escape number sign and pipe where they would be markup, and never escape parentheses -->
  <xsl:template match="text()[not(parent::code or parent::codeblock or parent::entry)]" mode="ast">
    <xsl:variable name="chars" as="xs:string"
                  select="concat('*_\\`\{\}\[\]',
                                 if (ancestor::tablecell) then '|' else '',
                                 if (ast:is-heading-markup(.)) then '#' else '')"/>
    <xsl:variable name="escaped" as="xs:string"
                  select="replace(., concat('([', $chars, '])'), '\\$1')"/>
    <xsl:value-of select="replace(replace(replace($escaped, '&amp;', '&amp;amp;'), '&gt;', '&amp;gt;'), '&lt;', '&amp;lt;')"/>
  </xsl:template>

  <!-- YAML header value. Quote everything that YAML could read as markup or as something else than a string. -->
  <xsl:template match="entry/text()[normalize-space(.)]" mode="ast">
    <xsl:variable name="value" as="xs:string" select="normalize-space(.)"/>
    <xsl:choose>
      <xsl:when test="matches($value, '^\p{L}[\p{L}\p{N} _./()\-]*$') and
                      not(matches($value, '^(true|false|yes|no|on|off|null|y|n)$', 'i'))">
        <xsl:value-of select="$value"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&quot;', replace($value, '([\\&quot;])', '\\$1'), '&quot;')"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Number signs start a heading at the start of a line and can end one in a heading -->
  <xsl:function name="ast:is-heading-markup" as="xs:boolean">
    <xsl:param name="text" as="text()"/>
    <xsl:variable name="block" as="element()?" select="$text/ancestor::*[ast:is-block(.)][1]"/>
    <xsl:variable name="starts-line" as="xs:boolean"
                  select="exists($text/preceding-sibling::node()[1]/self::linebreak) or
                          $text is ($block//text()[normalize-space(.)])[1]"/>
    <xsl:sequence select="exists($text/ancestor::header) or
                          ($starts-line and matches($text, '^\s*#{1,6}(\s|$)'))"/>
  </xsl:function>

  <!-- Wrap inline content next to block content into paragraphs -->
  <xsl:template match="component[ast:is-block(.)] |
                       tablecell[component[ast:is-block(.)]]"
                mode="flatten" priority="20">
    <xsl:variable name="content" as="element()">
      <div>
        <xsl:copy-of select="node() except prop"/>
      </div>
    </xsl:variable>
    <xsl:variable name="flattened" as="element()">
      <xsl:apply-templates select="$content" mode="#current"/>
    </xsl:variable>
    <xsl:copy>
      <xsl:copy-of select="@* | prop"/>
      <xsl:copy-of select="$flattened/node()"/>
    </xsl:copy>
  </xsl:template>

</xsl:stylesheet>
