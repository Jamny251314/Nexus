import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/search_result.dart';
import '../models/douban_movie.dart';
import '../utils/image_url.dart';

class PlayerDetailsPanel extends StatelessWidget {
  final ThemeData theme;
  final DoubanMovieDetails? doubanDetails;
  final SearchResult? currentDetail;
  final bool showCloseButton;
  final bool showTitle;

  const PlayerDetailsPanel({
    super.key,
    required this.theme,
    this.doubanDetails,
    this.currentDetail,
    this.showCloseButton = true,
    this.showTitle = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: showCloseButton 
            ? (isDarkMode ? const Color(0xFF1c1c1e) : Colors.white)
            : Colors.transparent,
      ),
      child: Column(
        children: [
          // 标题栏
          if (showTitle)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '详情',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (showCloseButton)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                ],
              ),
            ),
          if (!showTitle)
            const SizedBox(height: 8),
          Expanded(
            child: doubanDetails != null
                ? _buildDoubanDetailsPanel(context, isDarkMode)
                : _buildCurrentDetailPanel(context, isDarkMode),
          ),
        ],
      ),
    );
  }

  /// 构建豆瓣详情面板
  Widget _buildDoubanDetailsPanel(BuildContext context, bool isDarkMode) {
    final String title = doubanDetails!.title;
    final String cover = doubanDetails!.poster;
    final String year = doubanDetails!.year;
    final String? rate = doubanDetails!.rate;
    final List<String> genres = doubanDetails!.genres;
    final List<String> directors = doubanDetails!.directors;
    final List<String> writers = doubanDetails!.screenwriters;
    final List<String> actors = doubanDetails!.actors;
    final String summary = doubanDetails!.summary ?? '暂无简介';
    final List<String> countries = doubanDetails!.countries;
    final List<String> languages = doubanDetails!.languages;
    final String? duration = doubanDetails!.duration;
    final String? originalTitle = doubanDetails!.originalTitle;
    final int? totalEpisodes = doubanDetails!.totalEpisodes;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 主要信息区域（上下分布：上海报 / 下信息）
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCoverImage(context, cover, 'douban', isDarkMode,
                  width: double.infinity, height: 196),
              const SizedBox(height: 14),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (originalTitle != null &&
                  originalTitle.isNotEmpty &&
                  originalTitle != title)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    originalTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              if (rate != null && rate.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        rate,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStarRating(rate, isDarkMode),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              if (countries.isNotEmpty || languages.isNotEmpty)
                Text(
                  [
                    if (countries.isNotEmpty) countries.join(' | '),
                    if (languages.isNotEmpty) languages.join(' | '),
                  ].join(' | '),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                year,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              if (duration != null && duration.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  duration,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
              if (totalEpisodes != null && totalEpisodes > 1) ...[
                const SizedBox(height: 4),
                Text(
                  '全${totalEpisodes}集',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          // 标签区域
          if (genres.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '风格',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: genres
                      .map((genre) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.grey[700]
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              genre,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDarkMode
                                    ? Colors.grey[300]
                                    : Colors.grey[700],
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          const SizedBox(height: 16),
          // 制作信息
          if (directors.isNotEmpty || writers.isNotEmpty || actors.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '制作信息',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                _buildProductionInfo(directors, writers, actors, isDarkMode),
              ],
            ),
          const SizedBox(height: 16),
          // 简介
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '简介',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建当前详情面板（基于currentDetail）
  Widget _buildCurrentDetailPanel(BuildContext context, bool isDarkMode) {
    final String title = currentDetail?.title ?? '暂无标题';
    final String cover = currentDetail?.poster ?? '';
    final String year = currentDetail?.year ?? '未知年份';
    final String summary = currentDetail?.desc ?? '暂无简介';
    final String? sourceName = currentDetail?.sourceName;
    final String? class_ = currentDetail?.class_;
    final List<String> episodes = currentDetail?.episodes ?? [];
    final int totalEpisodes = episodes.length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 主要信息区域（上下分布：上海报 / 下信息）
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCoverImage(context, cover, currentDetail?.source, isDarkMode,
                  width: double.infinity, height: 196),
              const SizedBox(height: 14),
              Text(
                title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              if (sourceName != null && sourceName.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: isDarkMode ? Colors.grey[600]! : Colors.grey[400]!),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      sourceName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                year,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              if (totalEpisodes > 1) ...[
                const SizedBox(height: 4),
                Text(
                  '全${totalEpisodes}集',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          // 分类信息
          if (class_ != null && class_.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '分类',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: class_
                      .split(',')
                      .map((category) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.grey[700]
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              category.trim(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDarkMode
                                    ? Colors.grey[300]
                                    : Colors.grey[700],
                              ),
                            ),
                          ))
                      .toList(),
                ),
              ],
            ),
          const SizedBox(height: 16),
          // 简介
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '简介',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCoverImage(
    BuildContext context,
    String cover,
    String? source,
    bool isDarkMode, {
    double width = 120,
    double height = 160,
  }) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return SizedBox(
      width: width.isFinite ? width : null,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: cover.isNotEmpty
            ? FutureBuilder<String>(
                future: getImageUrl(cover, source),
                builder: (context, snapshot) {
                  final String imageUrl = snapshot.data ?? cover;
                  final headers = getImageRequestHeaders(imageUrl, source);

                  return CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                    width: width.isFinite ? width : null,
                    height: height,
                    cacheKey: imageUrl,
                    httpHeaders: headers,
                    memCacheWidth: width.isFinite ? (width * dpr).round() : null,
                    memCacheHeight: (height * dpr).round(),
                    placeholder: (context, url) => Container(
                      width: width.isFinite ? width : null,
                      height: height,
                      decoration: BoxDecoration(
                        color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: width.isFinite ? width : null,
                      height: height,
                      color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                      child: const Icon(Icons.movie, size: 50),
                    ),
                    fadeInDuration: const Duration(milliseconds: 200),
                    fadeOutDuration: const Duration(milliseconds: 100),
                  );
                },
              )
            : Container(
                width: width.isFinite ? width : null,
                height: height,
                color: isDarkMode ? Colors.grey[800] : Colors.grey[200],
                child: const Icon(Icons.movie, size: 50),
              ),
      ),
    );
  }

  Widget _buildStarRating(String rate, bool isDarkMode) {
    try {
      final rating = double.parse(rate);
      final double fiveStarRating = rating / 2.0;
      final int fullStars = fiveStarRating.floor();
      final bool hasHalfStar = (fiveStarRating - fullStars) >= 0.5;

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (index) {
          if (index < fullStars) {
            return const Icon(Icons.star, color: Colors.orange, size: 16);
          } else if (index == fullStars && hasHalfStar) {
            return Icon(Icons.star_half, color: Colors.grey[400], size: 16);
          } else {
            return Icon(Icons.star, color: Colors.grey[400], size: 16);
          }
        }),
      );
    } catch (e) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          5,
          (index) => Icon(Icons.star, color: Colors.grey[400], size: 16),
        ),
      );
    }
  }

  Widget _buildProductionInfo(
    List<String> directors,
    List<String> writers,
    List<String> actors,
    bool isDarkMode,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (directors.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                ),
                children: [
                  const TextSpan(
                    text: '导演: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: directors.join(' / ')),
                ],
              ),
            ),
          ),
        if (writers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                ),
                children: [
                  const TextSpan(
                    text: '编剧: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: writers.join(' / ')),
                ],
              ),
            ),
          ),
        if (actors.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: RichText(
              text: TextSpan(
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDarkMode ? Colors.grey[300] : Colors.grey[700],
                ),
                children: [
                  const TextSpan(
                    text: '主演: ',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: actors.join(' / ')),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
