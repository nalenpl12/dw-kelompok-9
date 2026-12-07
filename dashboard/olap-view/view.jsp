<%@ page session="true" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib uri="http://www.tonbeller.com/jpivot" prefix="jp" %>
<%@ taglib uri="http://www.tonbeller.com/wcf" prefix="wcf" %>
<%@ taglib uri="http://java.sun.com/jstl/core" prefix="c" %>
<%--
  view.jsp  |  Menampilkan satu query OLAP dengan JPivot.
  Dibuka sebagai view.jsp?query=<id>. Isi query (koneksi, schema, MDX awal, judul)
  ada di WEB-INF/queries/<id>.jsp, dibuat oleh buat_query.py.
  Diadaptasi dari testpage.jsp bawaan paket Mondrian + JPivot.
--%>
<!doctype html>
<html lang="id">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>OLAP view</title>
  <%-- CSS bawaan JPivot dan WCF dulu, lalu tema kita paling akhir agar menimpanya --%>
  <link rel="stylesheet" type="text/css" href="jpivot/table/mdxtable.css">
  <link rel="stylesheet" type="text/css" href="jpivot/navi/mdxnavi.css">
  <link rel="stylesheet" type="text/css" href="wcf/form/xform.css">
  <link rel="stylesheet" type="text/css" href="wcf/table/xtable.css">
  <link rel="stylesheet" type="text/css" href="wcf/tree/xtree.css">
  <link rel="stylesheet" type="text/css" href="css/olap-view.css">
</head>
<body>

<form action="view.jsp" method="post">

<%-- Memuat WEB-INF/queries/<query>.jsp sesuai parameter ?query= --%>
<wcf:include id="include01" httpParam="query" prefix="/WEB-INF/queries/" suffix=".jsp"/>
<c:if test="${query01 == null}">
  <jsp:forward page="/index.jsp"/>
</c:if>

<%-- Komponen JPivot: tabel, navigator, editor MDX, pengurutan, grafik, cetak, drill-through --%>
<jp:table id="table01" query="#{query01}"/>
<jp:navigator id="navi01" query="#{query01}" visible="false"/>
<wcf:form id="mdxedit01" xmlUri="/WEB-INF/jpivot/table/mdxedit.xml" model="#{query01}" visible="false"/>
<wcf:form id="sortform01" xmlUri="/WEB-INF/jpivot/table/sortform.xml" model="#{table01}" visible="false"/>
<jp:print id="print01"/>
<wcf:form id="printform01" xmlUri="/WEB-INF/jpivot/print/printpropertiesform.xml" model="#{print01}" visible="false"/>
<jp:chart id="chart01" query="#{query01}" visible="false"/>
<wcf:form id="chartform01" xmlUri="/WEB-INF/jpivot/chart/chartpropertiesform.xml" model="#{chart01}" visible="false"/>
<wcf:table id="query01.drillthroughtable" visible="false" selmode="none" editable="true"/>

<header class="pv-header"><div class="wrap">
  <a class="pv-brand" href="index.jsp">OLAP view</a>
  <%@ include file="/WEB-INF/nav.jspf" %>
</div></header>

<main class="wrap">
  <h1 class="pv-title"><c:out value="${title01}"/></h1>
  <p class="pv-desc"><c:out value="${desc01}"/></p>
  <p class="pv-sub">Penjelasan angka ini ada di laman
    <a href="<c:out value='${analysisUrl}'/>#<c:out value='${bagian01}'/>">Analysis, bagian <c:out value="${bagian01}"/></a>.</p>

  <%-- Toolbar --%>
  <div class="pv-card pv-toolbar">
  <wcf:toolbar id="toolbar01" bundle="com.tonbeller.jpivot.toolbar.resources">
    <wcf:scriptbutton id="cubeNaviButton" tooltip="toolb.cube" img="cube" model="#{navi01.visible}"/>
    <wcf:scriptbutton id="mdxEditButton" tooltip="toolb.mdx.edit" img="mdx-edit" model="#{mdxedit01.visible}"/>
    <wcf:scriptbutton id="sortConfigButton" tooltip="toolb.table.config" img="sort-asc" model="#{sortform01.visible}"/>
    <wcf:separator/>
    <wcf:scriptbutton id="levelStyle" tooltip="toolb.level.style" img="level-style" model="#{table01.extensions.axisStyle.levelStyle}"/>
    <wcf:scriptbutton id="hideSpans" tooltip="toolb.hide.spans" img="hide-spans" model="#{table01.extensions.axisStyle.hideSpans}"/>
    <wcf:scriptbutton id="propertiesButton" tooltip="toolb.properties" img="properties" model="#{table01.rowAxisBuilder.axisConfig.propertyConfig.showProperties}"/>
    <wcf:scriptbutton id="nonEmpty" tooltip="toolb.non.empty" img="non-empty" model="#{table01.extensions.nonEmpty.buttonPressed}"/>
    <wcf:scriptbutton id="swapAxes" tooltip="toolb.swap.axes" img="swap-axes" model="#{table01.extensions.swapAxes.buttonPressed}"/>
    <wcf:separator/>
    <wcf:scriptbutton model="#{table01.extensions.drillMember.enabled}" tooltip="toolb.navi.member" radioGroup="navi" id="drillMember" img="navi-member"/>
    <wcf:scriptbutton model="#{table01.extensions.drillPosition.enabled}" tooltip="toolb.navi.position" radioGroup="navi" id="drillPosition" img="navi-position"/>
    <wcf:scriptbutton model="#{table01.extensions.drillReplace.enabled}" tooltip="toolb.navi.replace" radioGroup="navi" id="drillReplace" img="navi-replace"/>
    <wcf:scriptbutton model="#{table01.extensions.drillThrough.enabled}" tooltip="toolb.navi.drillthru" id="drillThrough01" img="navi-through"/>
    <wcf:separator/>
    <wcf:scriptbutton id="chartButton01" tooltip="toolb.chart" img="chart" model="#{chart01.visible}"/>
    <wcf:scriptbutton id="chartPropertiesButton01" tooltip="toolb.chart.config" img="chart-config" model="#{chartform01.visible}"/>
    <wcf:separator/>
    <wcf:scriptbutton id="printPropertiesButton01" tooltip="toolb.print.config" img="print-config" model="#{printform01.visible}"/>
    <wcf:imgbutton id="printpdf" tooltip="toolb.print" img="print" href="./Print?cube=01&type=1"/>
    <wcf:imgbutton id="printxls" tooltip="toolb.excel" img="excel" href="./Print?cube=01&type=0"/>
  </wcf:toolbar>
  <wcf:render ref="toolbar01" xslUri="/WEB-INF/jpivot/toolbar/htoolbar.xsl" xslCache="true"/>
  </div>

  <c:if test="${query01.result.overflowOccured}">
    <div class="pv-alert">Hasil query terlalu besar dan dipotong. Kurangi drill down atau tambahkan filter.</div>
  </c:if>

  <%-- Panel yang muncul saat tombol toolbar ditekan --%>
  <c:if test="${navi01.visible}"><div class="pv-card pv-panel">
    <wcf:render ref="navi01" xslUri="/WEB-INF/jpivot/navi/navigator.xsl" xslCache="true"/></div></c:if>
  <c:if test="${mdxedit01.visible}"><div class="pv-card pv-panel"><h3>Editor MDX</h3>
    <wcf:render ref="mdxedit01" xslUri="/WEB-INF/wcf/wcf.xsl" xslCache="true"/></div></c:if>
  <c:if test="${sortform01.visible}"><div class="pv-card pv-panel">
    <wcf:render ref="sortform01" xslUri="/WEB-INF/wcf/wcf.xsl" xslCache="true"/></div></c:if>
  <c:if test="${chartform01.visible}"><div class="pv-card pv-panel">
    <wcf:render ref="chartform01" xslUri="/WEB-INF/wcf/wcf.xsl" xslCache="true"/></div></c:if>
  <c:if test="${printform01.visible}"><div class="pv-card pv-panel">
    <wcf:render ref="printform01" xslUri="/WEB-INF/wcf/wcf.xsl" xslCache="true"/></div></c:if>

  <%-- Filter aktif (slicer) --%>
  <div class="pv-card pv-slicer"><span class="label">Filter</span>
    <wcf:render ref="table01" xslUri="/WEB-INF/jpivot/table/mdxslicer.xsl" xslCache="true"/></div>

  <%-- Tabel pivot --%>
  <div class="pv-card pv-table">
    <wcf:render ref="table01" xslUri="/WEB-INF/jpivot/table/mdxtable.xsl" xslCache="true"/>
  </div>

  <%-- Drill-through: baris fakta di balik satu sel --%>
  <div class="pv-drill">
    <wcf:render ref="query01.drillthroughtable" xslUri="/WEB-INF/wcf/wcf.xsl" xslCache="true"/>
  </div>

  <%-- Grafik dari tabel yang sama --%>
  <c:if test="${chart01.visible}"><div class="pv-card pv-chart">
    <wcf:render ref="chart01" xslUri="/WEB-INF/jpivot/chart/chart.xsl" xslCache="true"/></div></c:if>
</main>

</form>
<footer class="pv-footer">Mondrian dan JPivot. <a href="index.jsp">Kembali ke daftar query</a></footer>
</body>
</html>
