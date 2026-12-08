<?php
/**
 * 首页：定位说明 + 主推产品一屏。
 *
 * 左边宽卡展示法语记忆 FRMEMO；
 * 右边窄卡展示产品主张与简短说明，下面是文章 / 关于两个入口。
 *
 * @package Argon
 */

/* 「文章」= WordPress 默认的全站文章列表（原来就是首页在渲染的那个列表）。
   首页改成 hero 之后，列表被挂在 /articles/，路由见 functions.php。
   用了朴素固定链接时 rewrite 不生效，退回查询参数那个地址。 */
$articles_url = get_option( 'permalink_structure' )
	? home_url( '/articles/' )
	: home_url( '/?xd_articles=1' );

$more_url  = $articles_url;
$about_url = home_url( '/about/' );

get_header();
?>

<?php
	/* 首页不显示侧栏（CSS 隐藏），但 DOM 要留着：pjax 从首页点进文章时，
	   侧栏的容器必须已经存在，否则只能整页刷新才出现。 */
	get_sidebar();
?>

<div id="primary" class="content-area front-page-content-area">
	<main id="main" class="site-main front-page-main" role="main">
		<h1 class="front-page-sr-title"><?php bloginfo( 'name' ); ?></h1>
		<section class="front-page-hub" aria-label="<?php esc_attr_e( '首页简介', 'argon' ); ?>">
			<div class="front-page-wrap">
				<div class="front-page-hero">
					<?php /* 左侧宽栏：主推产品，图标 + 一句话 + 两个出口（站内项目页 / App Store） */ ?>
					<div class="front-page-hero-product">
						<div>
							<?php /* 用 Icon Composer 导出的玻璃材质版（外发光晕圈已裁掉，投影交给 CSS，缩小时不会发糊） */ ?>
							<img class="front-page-product-icon" src="<?php echo esc_url( get_template_directory_uri() . '/assets/img/frmemo-icon-glass.png' ); ?>" width="88" height="88" alt="<?php esc_attr_e( '法语记忆 FRMEMO 图标', 'argon' ); ?>">
							<h3 class="front-page-product-name"><?php esc_html_e( '法语记忆', 'argon' ); ?> <span>FRMEMO</span></h3>
							<p class="front-page-product-tagline"><?php esc_html_e( '为法语学习者打造的记忆工具', 'argon' ); ?></p>
						</div>
						<div class="front-page-product-actions">
							<a class="front-page-product-action" href="<?php echo esc_url( home_url( '/category/projets/fr-pp-memo/' ) ); ?>"><?php esc_html_e( '了解产品', 'argon' ); ?> <span aria-hidden="true">↗</span></a>
							<a class="front-page-product-action" href="https://apps.apple.com/cn/app/id6760957823" target="_blank" rel="noopener">App Store <span aria-hidden="true">↗</span></a>
						</div>
					</div>

					<?php /* 右侧窄栏：产品主张 + 一句说明 */ ?>
					<div class="front-page-hero-intro">
						<div>
							<h2 class="front-page-hero-title"><?php esc_html_e( '创造有价值的产品', 'argon' ); ?></h2>
							<p class="front-page-hero-line"><?php esc_html_e( '关注产品、设计、商业与创新，持续探索从想法到产品、从产品到价值的过程。', 'argon' ); ?></p>
						</div>
						<a class="front-page-hero-more" href="<?php echo esc_url( $more_url ); ?>"><?php esc_html_e( '了解更多', 'argon' ); ?> <span aria-hidden="true">↗</span></a>
					</div>
				</div>

				<div class="front-page-makerflow-row">
					<div class="front-page-makerflow-copy"><span class="front-page-makerflow-kicker">A WORKFLOW FOR MAKERS</span><h2>Makerflow</h2><p><?php esc_html_e( '让灵感落地，让创造持续发生。把想法、行动与作品连接起来。', 'argon' ); ?></p></div>
					<a class="front-page-makerflow-link" href="https://xd.sh.cn/mf/"><?php esc_html_e( '探索 Makerflow', 'argon' ); ?> <span aria-hidden="true">↗</span></a>
				</div>

				<nav class="front-page-entry-grid" aria-label="<?php esc_attr_e( '站点入口', 'argon' ); ?>">
					<a class="front-page-entry" href="<?php echo esc_url( $articles_url ); ?>"><span>BLOG</span><strong><?php esc_html_e( '文章', 'argon' ); ?></strong></a>
					<a class="front-page-entry" href="<?php echo esc_url( $about_url ); ?>"><span>ABOUT</span><strong><?php esc_html_e( '关于', 'argon' ); ?></strong></a>
				</nav>
			</div>
		</section>
	</main>
</div>

<?php get_footer(); ?>
