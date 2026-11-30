import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../network/api_endpoints.dart';

/// Universal Ethiopian Bank Brand Logo component matching the HISABE web application.
/// Accurately renders official bank logos matching `public/logos/` both online (via server)
/// and offline (using authentic embedded vectors).
class BankBrandLogo extends StatelessWidget {
  final String name;
  final String? type;
  final String? logoFile;
  final double size;
  final bool isCircle;
  final EdgeInsetsGeometry? padding;

  const BankBrandLogo({
    super.key,
    required this.name,
    this.type,
    this.logoFile,
    this.size = 40,
    this.isCircle = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final lower = '$name ${type ?? ''}'.toLowerCase().trim();

    String? resolvedLogo = logoFile;
    String? assetPath;
    String? svgString;
    Widget? customWidget;
    Color borderColor = const Color(0xFFE2E8F0);
    Color bgColor = Colors.white;

    // 1. CBE Birr (Must check before CBE!)
    if (lower.contains('cbe birr') || lower.contains('cbebirr')) {
      assetPath = 'assets/banks/cbe_birr.png';
      borderColor = const Color(0xFF882B7A).withValues(alpha: 0.3);
    }
    // 2. M-PESA Safaricom
    else if (lower.contains('m-pesa') || lower.contains('mpesa') || lower.contains('safaricom')) {
      assetPath = 'assets/banks/mpesa.png';
      borderColor = const Color(0xFF00A859).withValues(alpha: 0.3);
    }
    // 3. Telebirr
    else if (lower.contains('telebirr') || lower.contains('tele birr') || lower.contains('127')) {
      resolvedLogo ??= 'tele_birr.svg';
      svgString = _kTelebirrSvg;
      borderColor = const Color(0xFFBAE6FD); // sky-200
    }
    // 4. Abay Bank (Official Real Logo)
    else if (lower.contains('abay') || lower.contains('ዓባይ')) {
      assetPath = 'assets/banks/abay.png';
      borderColor = const Color(0xFF004B87).withValues(alpha: 0.3);
    }
    // 5. Addis Bank / Addis International Bank (Official Real Logo)
    else if (lower.contains('addis') || lower.contains('አዲስ')) {
      assetPath = 'assets/banks/addis.png';
      borderColor = const Color(0xFF0072CE).withValues(alpha: 0.3);
    }
    // 6. Ahadu Bank (Official Real Logo)
    else if (lower.contains('ahadu') || lower.contains('አሃዱ')) {
      assetPath = 'assets/banks/ahadu.png';
      borderColor = const Color(0xFF800020).withValues(alpha: 0.3);
    }
    // 7. Amhara Bank (Official Real Logo)
    else if (lower.contains('amhara') || lower.contains('አማራ')) {
      assetPath = 'assets/banks/amhara.png';
      borderColor = const Color(0xFFFF8200).withValues(alpha: 0.3);
    }
    // 8. Awash Bank (Official Real Logo)
    else if (lower.contains('awash') || lower.contains('አዋሽ')) {
      assetPath = 'assets/banks/awash.png';
      borderColor = const Color(0xFFFF6600).withValues(alpha: 0.3);
    }
    // 9. Bank of Abyssinia (BOA) (Official Real Logo)
    else if (lower.contains('abyssinia') || lower.contains('boa') || lower.contains('አቢሲንያ')) {
      assetPath = 'assets/banks/boa.png';
      borderColor = const Color(0xFFEAA023).withValues(alpha: 0.3);
    }
    // 10. Berhan Bank (Official Real Logo)
    else if (lower.contains('berhan') || lower.contains('ብርሃን')) {
      assetPath = 'assets/banks/berhan.png';
      borderColor = const Color(0xFFD4AF37).withValues(alpha: 0.3);
    }
    // 11. Commercial Bank of Ethiopia (CBE) (Official Real Logo)
    else if (lower.contains('cbe') || lower.contains('commercial bank') || lower.contains('ንግድ ባንክ')) {
      assetPath = 'assets/banks/cbe.png';
      borderColor = const Color(0xFF702082).withValues(alpha: 0.4);
    }
    // 12. Cooperative Bank of Oromia (Coop) (Official Real Logo)
    else if (lower.contains('coop') || lower.contains('cooperative') || lower.contains('ኮኦፕ')) {
      assetPath = 'assets/banks/coop.png';
      borderColor = const Color(0xFF00843D).withValues(alpha: 0.3);
    }
    // 13. Dashen Bank (Official Real Logo)
    else if (lower.contains('dashen') || lower.contains('ዳሸን') || lower.contains('amole')) {
      assetPath = 'assets/banks/dashen.png';
      borderColor = const Color(0xFF1B365D).withValues(alpha: 0.3);
    }
    // 14. Enat Bank (Official Real Logo)
    else if (lower.contains('enat') || lower.contains('እናት')) {
      assetPath = 'assets/banks/enat.png';
      borderColor = const Color(0xFFE91E63).withValues(alpha: 0.3);
    }
    // 15. Global Bank Ethiopia (Official Real Logo)
    else if (lower.contains('global') || lower.contains('ግሎባል')) {
      assetPath = 'assets/banks/global.png';
      borderColor = const Color(0xFF005696).withValues(alpha: 0.3);
    }
    // 16. Gadaa Bank (Official Real Logo)
    else if (lower.contains('gadaa') || lower.contains('gada') || lower.contains('ገዳ')) {
      assetPath = 'assets/banks/gadaa.png';
      borderColor = const Color(0xFFD32F2F).withValues(alpha: 0.3);
    }
    // 17. Hibret Bank (United Bank) (Official Real Logo)
    else if (lower.contains('hibret') || lower.contains('united bank') || lower.contains('ህብረት')) {
      assetPath = 'assets/banks/hibret.png';
      borderColor = const Color(0xFF00A3E0).withValues(alpha: 0.3);
    }
    // 18. Anbessa / Lion International Bank (Official Real Logo)
    else if (lower.contains('anbesa') || lower.contains('anbessa') || lower.contains('lion') || lower.contains('lib') || lower.contains('አንበሳ')) {
      assetPath = 'assets/banks/anbessa.png';
      borderColor = const Color(0xFFD4AF37).withValues(alpha: 0.3);
    }
    // 19. Wegagen Bank (Official Real Logo)
    else if (lower.contains('wegagen') || lower.contains('ወጋገን')) {
      assetPath = 'assets/banks/wegagen.png';
      borderColor = const Color(0xFFFF6F00).withValues(alpha: 0.3);
    }
    // 20. Nib International Bank (Official Real Logo)
    else if (lower.contains('nib') || lower.contains('ኒብ')) {
      assetPath = 'assets/banks/nib.png';
      borderColor = const Color(0xFFE5A118).withValues(alpha: 0.3);
    }
    // 21. Zemen Bank (Official Real Logo)
    else if (lower.contains('zemen') || lower.contains('ዘመን')) {
      assetPath = 'assets/banks/zemen.png';
      borderColor = const Color(0xFFD81B60).withValues(alpha: 0.3);
    }
    // 22. Oromia Bank (Official Real Logo)
    else if (lower.contains('oromia') || lower.contains('oromiyaa') || lower.contains('ኦሮሚያ')) {
      assetPath = 'assets/banks/oromia.png';
      borderColor = const Color(0xFF00853F).withValues(alpha: 0.3);
    }
    // 23. Bunna Bank (Official Real Logo)
    else if (lower.contains('bunna') || lower.contains('ቡና')) {
      assetPath = 'assets/banks/bunna.png';
      borderColor = const Color(0xFF6D2411).withValues(alpha: 0.3);
    }
    // 24. Hijra Bank (Official Real Logo)
    else if (lower.contains('hijra') || lower.contains('ሂጅራ')) {
      assetPath = 'assets/banks/hijra.png';
      borderColor = const Color(0xFF0072CE).withValues(alpha: 0.3);
    }
    // 25. ZamZam Bank (Official Real Logo)
    else if (lower.contains('zamzam') || lower.contains('zam zam') || lower.contains('ዘምዘም')) {
      assetPath = 'assets/banks/zamzam.png';
      borderColor = const Color(0xFF00897B).withValues(alpha: 0.3);
    }
    // 26. Siinqee Bank (Official Real Logo)
    else if (lower.contains('siinqee') || lower.contains('sinqee') || lower.contains('ሲንቄ')) {
      assetPath = 'assets/banks/siinqee.png';
      borderColor = const Color(0xFF7CB342).withValues(alpha: 0.3);
    }
    // 27. Tsedey Bank (Official Real Logo)
    else if (lower.contains('tsedey') || lower.contains('tseday') || lower.contains('ፀደይ')) {
      assetPath = 'assets/banks/tsedey.png';
      borderColor = const Color(0xFF2E7D32).withValues(alpha: 0.3);
    }
    // 28. Shabelle Bank (Official Real Logo)
    else if (lower.contains('shabelle') || lower.contains('ሸበሌ')) {
      assetPath = 'assets/banks/shabelle.png';
      borderColor = const Color(0xFF00838F).withValues(alpha: 0.3);
    }
    // 29. Tsehay Bank (Official Real Logo)
    else if (lower.contains('tsehay') || lower.contains('ፀሐይ') || lower.contains('ጸሐይ')) {
      assetPath = 'assets/banks/tsehay.png';
      borderColor = const Color(0xFFFFB300).withValues(alpha: 0.3);
    }
    // 30. Sidama Bank (Official Real Logo)
    else if (lower.contains('sidama') || lower.contains('ሲዳማ')) {
      assetPath = 'assets/banks/sidama.png';
      borderColor = const Color(0xFF00897B).withValues(alpha: 0.3);
    }
    // 31. Rammis Bank (Remiss Bank) - Official Navy Blue with Silver R & crescent
    else if (lower.contains('rammis') || lower.contains('remiss') || lower.contains('remis') || lower.contains('ramis') || lower.contains('ራሚስ')) {
      assetPath = 'assets/banks/rammis.png';
      borderColor = const Color(0xFF003876).withValues(alpha: 0.5);
    }
    // 30. Physical Cash / Wallet
    else if (type == 'cash' || lower.contains('cash') || lower.contains('wallet') || lower.contains('ብር')) {
      customWidget = Center(
        child: Text('💵', style: TextStyle(fontSize: size * 0.48)),
      );
      bgColor = const Color(0xFFECFDF5);
      borderColor = const Color(0xFFA7F3D0);
    }
    // 31. Savings
    else if (type == 'savings' || lower.contains('savings')) {
      customWidget = Center(
        child: Text('🐷', style: TextStyle(fontSize: size * 0.48)),
      );
      bgColor = const Color(0xFFFFF1F2);
      borderColor = const Color(0xFFFECDD3);
    }
    // 32. Digital / Crypto
    else if (type == 'digital' || lower.contains('crypto') || lower.contains('binance')) {
      customWidget = Center(
        child: Text('🌐', style: TextStyle(fontSize: size * 0.48)),
      );
      bgColor = const Color(0xFFEFF6FF);
      borderColor = const Color(0xFFBFDBFE);
    }

    final borderRadius = isCircle ? null : BorderRadius.circular(size * 0.28);
    final shape = isCircle ? BoxShape.circle : BoxShape.rectangle;

    // Offline widget fallback
    Widget offlineWidget;
    if (assetPath != null) {
      offlineWidget = Padding(
        padding: padding ?? EdgeInsets.all(size * 0.05),
        child: Image.asset(
          assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _buildFallbackInitials(name, size, shape, borderRadius),
        ),
      );
    } else if (svgString != null) {
      offlineWidget = Padding(
        padding: padding ?? EdgeInsets.all(size * 0.08),
        child: SvgPicture.string(
          svgString,
          width: size,
          height: size,
          fit: BoxFit.contain,
        ),
      );
    } else if (customWidget != null) {
      offlineWidget = customWidget;
    } else {
      offlineWidget = _buildFallbackInitials(name, size, shape, borderRadius);
    }

    // Attempt loading from web server if resolvedLogo is present and server is configured
    Widget finalContent = offlineWidget;
    if (assetPath == null && resolvedLogo != null && resolvedLogo.isNotEmpty && !resolvedLogo.endsWith('.svg')) {
      final serverOrigin = _getServerOrigin();
      if (serverOrigin != null) {
        final networkUrl = '$serverOrigin/logos/$resolvedLogo';
        finalContent = Image.network(
          networkUrl,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => offlineWidget,
        );
      }
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: shape,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: finalContent,
    );
  }

  static Widget _buildFallbackInitials(String name, double size, BoxShape shape, BorderRadius? borderRadius) {
    final initials = _getInitials(name);
    final gradientColors = _getGradientForName(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: borderRadius,
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.36,
          ),
        ),
      ),
    );
  }

  static String? _getServerOrigin() {
    try {
      final base = ApiEndpoints.baseUrl;
      final uri = Uri.tryParse(base);
      if (uri != null && uri.host.isNotEmpty) {
        final portStr = uri.hasPort ? ':${uri.port}' : '';
        return '${uri.scheme}://${uri.host}$portStr';
      }
    } catch (_) {}
    return null;
  }

  static String _getInitials(String name) {
    final cleaned = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '');
    if (cleaned.isEmpty) return 'NB';
    final parts = cleaned.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : cleaned.length).toUpperCase();
  }

  static List<Color> _getGradientForName(String name) {
    const palettes = [
      [Color(0xFF2563EB), Color(0xFF1E3A8A)], // Blue
      [Color(0xFF059669), Color(0xFF064E3B)], // Emerald
      [Color(0xFFD97706), Color(0xFF78350F)], // Amber
      [Color(0xFF9333EA), Color(0xFF581C87)], // Purple
      [Color(0xFFE11D48), Color(0xFF881337)], // Rose
      [Color(0xFF0891B2), Color(0xFF164E63)], // Cyan
      [Color(0xFF7C3AED), Color(0xFF4C1D95)], // Violet
      [Color(0xFF475569), Color(0xFF0F172A)], // Slate
    ];
    int hash = 0;
    for (int i = 0; i < name.length; i++) {
      hash = name.codeUnitAt(i) + ((hash << 5) - hash);
    }
    return palettes[hash.abs() % palettes.length];
  }

  // ── Authentic Bank Vector Builders ─────────────────────────────────────────

  /// Commercial Bank of Ethiopia (CBE) - Official Golden Horn (Meleket) & Purple Ring
  Widget _buildCbeLogo() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.all(size * 0.08),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Purple Circular Ring
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6B21A8), width: size * 0.09),
            ),
          ),
          // Inner Golden Horn (Meleket) Shape
          CustomPaint(
            size: Size(size * 0.65, size * 0.65),
            painter: _CbeMeleketPainter(),
          ),
        ],
      ),
    );
  }

  /// M-PESA Safaricom - Official Green Badge with Red Ellipse & White "S"
  Widget _buildMpesaLogo() {
    return Container(
      color: const Color(0xFF00A859), // Safaricom Green
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Red tilted ellipse
          Transform.rotate(
            angle: -0.25,
            child: Container(
              width: size * 0.72,
              height: size * 0.44,
              decoration: BoxDecoration(
                color: const Color(0xFFE30613),
                borderRadius: BorderRadius.all(Radius.elliptical(size * 0.72, size * 0.44)),
              ),
            ),
          ),
          // White stylized S
          Center(
            child: Text(
              'S',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                fontSize: size * 0.44,
                height: 1.0,
              ),
            ),
          ),
          // Bottom white tag
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 0.5),
              child: Center(
                child: Text(
                  'm-pesa',
                  style: TextStyle(
                    color: const Color(0xFF00A859),
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.17,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Bank of Abyssinia (BOA) - Official Gold Star on Navy Field
  Widget _buildAbyssiniaLogo() {
    return Container(
      color: const Color(0xFF0B2545), // BOA Navy
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Gold 8-point geometric star
            Icon(Icons.star_rounded, color: const Color(0xFFFBBF24), size: size * 0.58),
            // White center dot
            Container(
              width: size * 0.16,
              height: size * 0.16,
              decoration: const BoxDecoration(
                color: Color(0xFF0B2545),
                shape: BoxShape.circle,
              ),
            ),
            Text(
              'BOA',
              style: TextStyle(
                color: const Color(0xFFFBBF24),
                fontWeight: FontWeight.w900,
                fontSize: size * 0.16,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Cooperative Bank of Oromia (Coopbank) - Official Green/Orange Swirl
  Widget _buildCoopLogo() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.all(size * 0.1),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: size * 0.22,
                height: size * 0.22,
                decoration: const BoxDecoration(
                  color: Color(0xFF15803D), // Forest Green
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 2),
              Container(
                width: size * 0.22,
                height: size * 0.22,
                decoration: const BoxDecoration(
                  color: Color(0xFFEA580C), // Orange
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'COOP',
            style: TextStyle(
              color: const Color(0xFF15803D),
              fontWeight: FontWeight.w900,
              fontSize: size * 0.22,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWegagenLogo() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Text(
          'WEGAGEN',
          style: TextStyle(
            color: const Color(0xFFC2410C),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.18,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }

  Widget _buildNibLogo() {
    return Container(
      color: const Color(0xFFFFFBEB),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.api_rounded, color: Color(0xFFD97706), size: 18),
            Text(
              'NIB',
              style: TextStyle(
                color: const Color(0xFF1E40AF),
                fontWeight: FontWeight.w900,
                fontSize: size * 0.22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnatLogo() {
    return Container(
      color: const Color(0xFFFDF2F8),
      child: Center(
        child: Text(
          'ENAT',
          style: TextStyle(
            color: const Color(0xFFBE185D),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.24,
          ),
        ),
      ),
    );
  }

  Widget _buildOromiaLogo() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Text(
          'OB',
          style: TextStyle(
            color: const Color(0xFF16A34A),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.36,
          ),
        ),
      ),
    );
  }

  Widget _buildBerhanLogo() {
    return Container(
      color: const Color(0xFFFFFBEB),
      child: Center(
        child: Text(
          'BERHAN',
          style: TextStyle(
            color: const Color(0xFFB45309),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.19,
          ),
        ),
      ),
    );
  }

  Widget _buildBunnaLogo() {
    return Container(
      color: const Color(0xFFFEF3C7),
      child: Center(
        child: Text(
          'BUNNA',
          style: TextStyle(
            color: const Color(0xFF78350F),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.20,
          ),
        ),
      ),
    );
  }

  Widget _buildHijraLogo() {
    return Container(
      color: const Color(0xFFECFDF5),
      child: Center(
        child: Text(
          'HIJRA',
          style: TextStyle(
            color: const Color(0xFF065F46),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.22,
          ),
        ),
      ),
    );
  }

  Widget _buildZamzamLogo() {
    return Container(
      color: const Color(0xFFF0FDFA),
      child: Center(
        child: Text(
          'ZAMZAM',
          style: TextStyle(
            color: const Color(0xFF0F766E),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.18,
          ),
        ),
      ),
    );
  }

  Widget _buildSiinqeeLogo() {
    return Container(
      color: const Color(0xFFECFDF5),
      child: Center(
        child: Text(
          'SIINQEE',
          style: TextStyle(
            color: const Color(0xFF065F46),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.18,
          ),
        ),
      ),
    );
  }

  Widget _buildTsedeyLogo() {
    return Container(
      color: const Color(0xFFEFF6FF),
      child: Center(
        child: Text(
          'TSEDEY',
          style: TextStyle(
            color: const Color(0xFF1D4ED8),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.18,
          ),
        ),
      ),
    );
  }

  Widget _buildGadaaLogo() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Text(
          'GADAA',
          style: TextStyle(
            color: const Color(0xFFDC2626),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.19,
          ),
        ),
      ),
    );
  }

  Widget _buildShabelleLogo() {
    return Container(
      color: const Color(0xFFF0F9FF),
      child: Center(
        child: Text(
          'SHABELLE',
          style: TextStyle(
            color: const Color(0xFF0284C7),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.16,
          ),
        ),
      ),
    );
  }

  /// Commercial Bank of Ethiopia (CBE) — Gold medallion coin with purple ring
  Widget _buildCbeBankLogo() {
    return Container(
      color: Colors.white,
      child: Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer gold gear-ring
            Container(
              width: size * 0.92,
              height: size * 0.92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const SweepGradient(
                  colors: [
                    Color(0xFFB8860B),
                    Color(0xFFDAA520),
                    Color(0xFFFFD700),
                    Color(0xFFFDE68A),
                    Color(0xFFDAA520),
                    Color(0xFFB8860B),
                  ],
                ),
              ),
            ),
            // Purple inner ring
            Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF6B21A8),
              ),
            ),
            // Inner gold coin face
            Container(
              width: size * 0.58,
              height: size * 0.58,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0xFFFDE68A), Color(0xFFD97706)],
                  radius: 0.8,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'CBE',
                      style: TextStyle(
                        color: const Color(0xFF6B21A8),
                        fontWeight: FontWeight.w900,
                        fontSize: size * 0.18,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// CBE Birr - Official purple brand: dark purple bg, "CBE" small + big "Birr" + flame dot
  Widget _buildCbeBirrLogo() {
    return Container(
      color: const Color(0xFF8B1E8B), // official CBE Birr purple
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Yellow/gold flame dot accent (top right of "i")
          Positioned(
            top: size * 0.10,
            right: size * 0.18,
            child: Container(
              width: size * 0.14,
              height: size * 0.19,
              decoration: const BoxDecoration(
                color: Color(0xFFF5A623),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(100),
                  topRight: Radius.circular(100),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
              ),
            ),
          ),
          // "CBE" text (small, top)
          Positioned(
            top: size * 0.14,
            left: size * 0.08,
            child: Text(
              'CBE',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.20,
                letterSpacing: 1.0,
              ),
            ),
          ),
          // "Birr" text (large, center-bottom)
          Positioned(
            bottom: size * 0.12,
            left: size * 0.06,
            right: size * 0.06,
            child: Text(
              'Birr',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.36,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  /// Rammis Bank — Official deep navy blue, large silver "R" with crescent arc
  Widget _buildRammisLogo() {
    return Container(
      color: const Color(0xFF003876),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Silver crescent arc (right side, like a backward "C")
          Positioned(
            right: size * 0.04,
            child: CustomPaint(
              size: Size(size * 0.65, size * 0.80),
              painter: _RammisCrescentPainter(),
            ),
          ),
          // Large silver/grey "R" — positioned slightly left of center
          Positioned(
            left: size * 0.08,
            child: Text(
              'R',
              style: TextStyle(
                color: const Color(0xFFB0BEC5), // silver-grey
                fontWeight: FontWeight.bold,
                fontSize: size * 0.60,
                height: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAhaduLogo() {
    return Container(
      color: const Color(0xFFF0F9FF),
      child: Center(
        child: Text(
          'AHADU',
          style: TextStyle(
            color: const Color(0xFF0369A1),
            fontWeight: FontWeight.w900,
            fontSize: size * 0.19,
          ),
        ),
      ),
    );
  }
}

/// Custom Painter for Commercial Bank of Ethiopia's Meleket (Golden Horn)
class _CbeMeleketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final goldPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFDE047), Color(0xFFD97706), Color(0xFF92400E)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    final path = Path();
    // Horn Bell (opening on the upper right)
    path.moveTo(w * 0.75, h * 0.20);
    path.cubicTo(w * 0.85, h * 0.28, w * 0.70, h * 0.45, w * 0.55, h * 0.55);
    // Body curving towards mouthpiece at bottom left
    path.cubicTo(w * 0.40, h * 0.65, w * 0.25, h * 0.75, w * 0.18, h * 0.85);
    path.cubicTo(w * 0.12, h * 0.90, w * 0.10, h * 0.80, w * 0.16, h * 0.72);
    // Inner loop curve
    path.cubicTo(w * 0.28, h * 0.58, w * 0.45, h * 0.42, w * 0.60, h * 0.30);
    path.close();

    canvas.drawPath(path, goldPaint);

    // Mouthpiece ring
    final ringPaint = Paint()
      ..color = const Color(0xFFB45309)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.16, h * 0.80), w * 0.07, ringPaint);

    // Bell oval rim
    final bellPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.04;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.72, h * 0.24), width: w * 0.22, height: h * 0.14),
      bellPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Rammis Bank crescent arc painter (silver crescent on navy background)
class _RammisCrescentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The crescent is drawn as a large arc on the right side of the logo.
    // Center it slightly right of the widget center so it wraps around the R.
    final center = Offset(w * 0.55, h / 2);
    final r = w * 0.46;

    final paint = Paint()
      ..color = const Color(0xFF90A4AE) // silver-grey
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.10
      ..strokeCap = StrokeCap.round;

    // Arc from ~315° to ~45° going through the right side (clockwise).
    // In radians: start = -3π/4 going 3π/2 to cover the right side.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -2.4,  // start angle (radians): upper right area
      4.8,   // sweep angle: nearly full circle, leaving gap at the left
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────────────────────────────────────────────────────────────────
// AUTHENTIC ETHIOPIAN BANK VECTOR SVGs (Exact XML from public/logos/)
// ─────────────────────────────────────────────────────────────────────────────

/// Telebirr - Exact Inkscape Vector from public/logos/tele_birr.svg
const String _kTelebirrSvg = '''<svg version="1.1" viewBox="0 0 682.67 682.67" xmlns="http://www.w3.org/2000/svg">
  <g transform="translate(-87.77,13.02)">
    <path fill="#0172bb" d="M 510.68,657.13 C 436.88,646.39 382.78,592.20 371.83,518.04 c -2.31,-15.63 -1.99,-42.11 0.69,-56.75 0.74,-4.03 4.67,-26.23 8.74,-49.33 4.07,-23.10 11.30,-64.08 16.06,-91.06 4.76,-26.98 9.56,-50.80 10.66,-52.93 1.10,-2.13 4.21,-5.55 6.90,-7.61 l 4.90,-3.74 h 144.55 144.55 l 3.89,4.35 c 7.26,8.13 4.29,20.56 -6.67,27.95 -4.49,3.02 -4.62,3.03 -56.63,3.04 -56.63,0.00 -68.12,0.86 -91.15,6.77 -54.67,14.03 -106.67,56.88 -132.29,109.02 -31.60,64.29 -23.70,132.95 20.30,176.26 42.19,41.53 108.49,50.31 165.15,21.88 51.72,-25.95 86.53,-85.11 78.00,-132.55 -6.80,-37.81 -38.98,-63.92 -78.93,-64.01 -39.10,-0.10 -78.01,31.41 -86.62,70.13 -7.10,31.90 10.08,57.14 41.20,60.56 7.88,0.86 9.98,1.63 12.50,4.57 3.52,4.09 3.81,7.36 1.10,12.58 -3.56,6.89 -7.86,8.57 -19.95,7.78 -24.84,-1.63 -44.43,-14.55 -55.31,-36.49 -14.71,-29.66 -4.24,-73.56 25.05,-104.98 14.44,-15.50 40.51,-31.09 60.81,-36.37 12.63,-3.28 40.38,-3.23 52.66,0.10 40.70,11.04 67.39,40.88 73.42,82.10 4.17,28.53 -5.98,69.31 -24.77,99.45 -27.92,44.80 -76.26,78.13 -127.37,87.83 -11.83,2.24 -39.10,2.55 -52.58,0.58 z M 307.74,474.00 c -2.34,-1.02 -5.26,-3.81 -6.50,-6.20 -1.97,-3.81 -2.06,-5.70 -0.75,-15.10 9.84,-70.44 -25.97,-131.72 -89.20,-152.68 -12.57,-4.17 -24.21,-6.37 -39.30,-7.44 -7.33,-0.52 -14.85,-1.72 -16.71,-2.67 -4.94,-2.52 -7.10,-7.45 -6.31,-14.42 0.86,-7.65 5.33,-13.86 12.23,-16.99 5.16,-2.35 10.71,-2.48 100.80,-2.51 92.17,-0.02 95.47,0.06 99.59,2.57 8.78,5.35 9.03,2.52 -9.48,107.06 -9.19,51.88 -17.56,95.98 -18.61,98.00 -2.61,5.03 -7.29,9.01 -12.70,10.82 -5.74,1.92 -7.79,1.85 -13.05,-0.43 z M 425.06,217.02 c -2.96,-1.43 -7.07,-8.47 -7.07,-12.12 0,-5.87 33.75,-191.23 35.40,-194.42 3.14,-6.07 10.85,-10.53 18.22,-10.53 5.12,0 7.17,0.75 10.69,3.90 4.31,3.86 4.35,4.00 3.72,13.67 -0.35,5.37 -0.62,19.37 -0.61,31.10 0.03,17.91 0.52,23.15 3.06,32.67 6.83,25.54 16.90,43.50 34.10,60.84 18.72,18.87 37.96,29.84 64.14,36.55 10.59,2.72 16.22,3.15 49.94,3.83 41.72,0.85 42.19,0.94 46.09,9.15 2.51,5.29 1.64,10.93 -2.76,17.74 -6.29,9.75 1.41,9.22 -132.20,9.12 -81.60,-0.06 -120.73,-0.54 -122.73,-1.51 z"/>
  </g>
</svg>''';

/// CBE Birr - Exact Inkscape Vector from public/logos/cbe_birr_normal.svg
const String _kCbeBirrSvg = '''<svg width="512" height="356" viewBox="0 0 135.47 94.192" xmlns="http://www.w3.org/2000/svg">
  <g transform="matrix(.013157 0 0 .013157 .0075 .0012)" fill="#882b7a">
    <path d="m0 3565v-3565h10290v7130h-10290zm2778 1829c90-7 167-16 171-18 4-3 43-12 87-21 357-73 645-219 875-445 178-176 289-370 334-585 52-256-48-522-241-637-30-18-54-35-54-39 0-3 26-23 58-44 168-111 313-247 370-346 44-80 78-183 92-284 11-78 11-101-3-168-73-355-432-576-1002-617-194-14-566 8-785 46-14 2-68 11-120 19-157 25-456 96-471 112-4 4-21 62-39 128-17 66-74 280-126 475-53 195-104 387-114 425-10 39-27 104-38 145-45 168-134 501-159 595-14 55-41 154-59 220s-78 293-134 505-104 393-106 402c-7 24 17 32 188 62 203 36 355 53 573 66 105 6 204 13 220 14 74 8 334 2 483-10zm2421-112c11-37 44-159 75-272 55-208 140-520 197-730 17-63 46-169 64-235s44-163 58-215 51-189 83-305c31-115 64-236 73-268 15-55 15-60-4-95-31-58-65-68-228-70-78-1-222-5-319-8l-178-7v-23c0-13 5-44 12-69 7-24 9-47 6-50-10-10-79-8-90 3-12 12-45 127-273 977-56 206-185 689-221 825-24 91-70 263-102 382-33 120-57 219-56 221 1 1 201 3 443 4l440 2zm1172 23c30-119 92-348 109-405 18-61 35-127 146-555 25-93 60-224 78-290 19-66 48-174 65-240 53-199 44-183 127-221 41-18 102-41 136-50 76-20 230-44 241-37 4 2 51 6 105 8 105 5 196 18 280 42 30 8 55 13 56 11 6-7 103-364 126-463 6-26-5-34-62-43-289-49-689-33-1071 44-169 34-386 96-456 131s-41-51-251 748c-60 231-117 445-125 475-63 228-232 876-230 880 2 3 163 5 359 5h357zm1831 20c4-11 44-157 88-325 87-329 158-594 280-1050 23-85 50-189 61-230s27-82 37-91c18-17 132-63 237-95 50-16 91-19 235-18 169 1 222 8 395 50 18 5 23-5 44-88 13-51 40-156 61-233s39-147 41-155c5-20-81-36-266-50-330-23-724 20-1104 121-104 27-254 82-274 100-5 3-22 56-37 115-16 60-54 204-85 319-31 116-80 302-110 415-29 113-70 266-90 340s-54 203-75 285c-51 197-113 432-139 524-11 41-19 77-17 80s163 6 357 6c340-1 353-1 361-20zm-5372-3424c47-13 91-29 98-36 7-6 21-43 31-81s22-78 27-88c6-16 4-18-12-12-168 69-313 99-382 78-46-14-89-53-108-99-23-54-18-178 10-246 45-108 123-199 204-238 91-44 185-35 335 33 37 17 69 29 70 27 5-6 47-165 47-177s-101-46-187-63c-264-50-538 88-653 326-67 140-90 269-65 366 31 121 92 189 201 222 76 24 276 17 384-12zm713 19c118-17 248-87 311-167 36-45 76-138 76-178 0-42-32-108-66-134l-29-23 25-20c105-83 140-146 125-225-16-88-83-139-225-169-69-15-213-15-285-1-11 3-50 10-87 17s-73 17-81 24c-8 6-38 99-67 206s-63 233-75 280c-35 127-95 357-95 362 0 4 60 16 170 32 54 7 238 5 303-4zm1168-85c10-38 19-73 19-77 0-5-110-8-245-8-227 0-245-1-245-17 0-19 47-193 53-200 3-2 104-4 225-5l220-2 17-60c9-34 19-69 21-78 5-17-10-18-215-18-178 0-221-3-221-13 0-18 38-165 45-177 4-6 107-10 249-10h244l16-63c8-35 18-71 22-81 6-15-21-16-352-14l-357 3-43 150c-47 167-194 726-194 738 0 4 163 6 361 5l361-3z"/>
    <path d="m2395 4834c-94-12-165-27-165-34 0-5 16-66 35-137 19-70 67-252 108-403l74-275 314-3c371-3 483 6 578 49 36 17 76 40 90 52 34 32 61 95 61 147 0 57-34 198-59 248-58 113-173 213-315 275-149 64-229 78-476 82-118 2-228 1-245-1z"/>
  </g>
  <g transform="matrix(.013157 0 0 .013157 -1.213 -1.9244)" fill="#e0aa49">
    <path d="m5778.5 3166c-9-18-86-138-172-268-214-322-197-282-155-364 49-92 138-175 249-228 63-30 145-56 317-99 333-82 444-133 548-249 27-31 62-80 76-109 30-61 32-60 86 26 18 28 53 82 78 119 106 157 238 359 244 375 8 20-25 86-76 155-73 98-196 170-373 218-50 14-107 29-126 35-19 5-75 19-125 30-49 12-99 25-110 29-11 5-45 16-75 26-136 44-274 159-334 278-15 31-30 57-32 57s-11-14-20-31z"/>
  </g>
</svg>''';

/// Dashen Bank - Exact Inkscape Vector from public/logos/dashen_bank.svg
const String _kDashenSvg = '''<svg width="512" height="512" viewBox="0 0 135.47 135.47" xmlns="http://www.w3.org/2000/svg">
  <path fill="#172169" d="m 67.937,53.362 c -15.925,0 -31.91,-0.052 -47.827,0.338 -2.946,0.072 -5.903,0.003 -8.851,0.003 -1.282,0 -2.837,-0.237 -4.085,0.071 -1.796,0.444 -5.135,2.754 -6.414,4.098 -0.934,0.982 -0.395,3.897 -0.395,5.184 0,4.818 0.17,9.631 0.17,14.455 V 135.33 H 135.34 V 3.534 c -12.63,0 -25.347,-0.388 -37.955,0.163 -3.221,0.141 -6.477,0.007 -9.702,0.007 -1.312,0 -2.99,-0.277 -4.255,0.087 -1.55,0.446 -3.059,1.923 -4.425,2.772 -3.793,2.355 -7.517,4.871 -11.233,7.345 -3.955,2.633 -7.96,5.189 -11.914,7.823 -0.861,0.573 -3.763,1.817 -3.911,2.907 -0.093,0.683 0.724,1.627 1.041,2.195 1.015,1.817 2.033,3.634 3.065,5.442 4.0,7.006 7.817,14.124 11.889,21.088 M 37.811,3.874 V 39.587 h -0.17 c -1.779,-3.355 -6.992,-3.512 -9.872,-1.709 -3.601,2.255 -4.549,7.583 -1.816,10.892 0.822,0.996 1.802,1.801 3.008,2.276 1.384,0.546 2.798,0.644 4.255,0.422 1.895,-0.289 3.275,-1.383 4.595,-2.698 0,0.677 -0.204,4.004 1.429,2.716 0.565,-0.446 0.273,-2.073 0.273,-2.716 V 13.908 c 0,-3.094 0.934,-7.776 -1.702,-10.034"/>
  <circle cx="67.7" cy="98.5" r="14" fill="#F97316"/>
</svg>''';

/// Awash Bank - Exact Inkscape Vector from public/logos/awash_international_bank.svg
const String _kAwashSvg = '''<svg width="456" height="93" viewBox="0 0 120.65 24.61" xmlns="http://www.w3.org/2000/svg">
  <g transform="matrix(.14274 0 0 .14274 7.85 57.72)">
    <g fill="#21205f">
      <path d="m116.45-293.01c-0.4-0.9-1-1.6-1.5-2.4-0.6-0.8-1.2-1.5-1.9-2.1s-1.5-1-2.5-1.4c-0.8-0.2-1.8-0.3-2.8-0.2-1.9 0.2-3.8 0.9-5.5 1.7-3.5 1.7-6.8 3.9-10 6.2s-6.3 4.7-9.4 7.1l-8.4 6.5c-2.8 2.2-5.7 4.2-8.5 6.3-2.9 2-5.8 4.1-8.8 5.9l-4.5 2.8-4.7 2.5c-3.1 1.8-6.5 3.1-9.8 4.6l-7.5 2.7-2.7 0.7-5.3 1.3c-1.8 0.4-3.6 0.6-5.4 1-3.6 0.7-7.2 0.9-10.8 1.2-3.6 0.1-7.2 0.3-10.8 0.2l-5.4-0.1-5.4-0.4c-0.5 0-0.9-0.1-1.4-0.1 20.8 15 48.1 20.9 74.9 13.6 28.8-7.8 50.3-28.9 59.5-54.8l-1.4-2.8z"/>
      <path d="m789.45-261.91-31.3-34 28-32.2-17.7 0.1-24.7 32.3 25.9 33.9zm-63.3 0.3 14.1-0.1-0.4-94.6-14.1 0.1zm-69.1 0.2h14.1l-0.1-27.3c-0.1-15.6 8.9-28.3 20.1-28.3 7.4 0 12.3 4.6 12.3 11.6l0.2 43.8 14-0.1-0.2-46.7c-0.1-12.3-10.3-20.4-25.6-20.3-8.7 0-16.4 6.6-21.1 16.6l-0.9-15.5-13.2 0.1z"/>
    </g>
    <g fill="#f7923a">
      <path d="m113.25-355.01c-1.3-2.6-2.7-5.1-4.2-7.6-17 3-32.3 4.6-45.8 4.6-28.2 0.1-48.7-6.2-61.2-19-4.8-4.9-7.8-10.2-9.7-15.2-15 8.4-27.2 21.2-34.8 36.6 16.7 10.4 77.7 41.2 155.7 0.6z"/>
    </g>
  </g>
</svg>''';

/// Hibret Bank - Exact Inkscape Vector from public/logos/hibret_bank.svg
const String _kHibretSvg = '''<svg width="512" height="150" viewBox="0 0 135.47 39.69" xmlns="http://www.w3.org/2000/svg">
  <g transform="matrix(.68398 0 0 .68398 -1.93 -4.27)" fill-rule="evenodd" fill="#4a176d">
    <path d="m31.358 38.606c-0.971 0.52-1.094 0.598-1.641 0.598-0.24 0-0.673-0.255-1.138-0.575 0 0-0.308-0.204-1.198-0.782-0.589-0.378-0.78-0.616-1.295-0.616-0.524 0-0.799 0.197-3.057 1.399-1.504 0.798-1.125 1.049-0.339 1.563 2.254 1.464 0.989 0.641 4.099 2.686 0.981 0.648 1.562 1.122 2.097 1.122 0.534 0 1.511-0.478 4.665-2.15 8.613-4.568 16.085-8.527 22.607-11.985l0.844-4.865z"/>
    <path d="m56.242 24.811c-6.522 3.458-13.994 7.417-22.607 11.985-3.154 1.672-4.131 2.15-4.665 2.15-0.536 0-1.116-0.474-2.097-1.122-3.11-2.045-1.844-1.221-4.099-2.686-0.785-0.513-1.165-0.765 0.339-1.563 2.258-1.202 2.533-1.399 3.057-1.399 0.515 0 0.706 0.239 1.295 0.616 0.89 0.578 1.198 0.782 1.198 0.782 0.466 0.32 0.899 0.575 1.138 0.575 0.548 0 0.671-0.078 1.641-0.598l24.799-13.605z"/>
  </g>
</svg>''';

/// Zemen Bank - Exact Vector from public/logos/zemen_bank.svg
const String _kZemenSvg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 227.89 90.71">
  <path fill="#d51d4f" d="M22.29,70.44c1.4-.41,2.83-.76,4.21-1.23,15.57-5.32,30.89-4.8,45.81,2.26A47.32,47.32,0,0,1,91.17,87.22a4.4,4.4,0,0,1,.88,2.27,19.63,19.63,0,0,1-1.94-1.41C77.54,76.26,62.34,73.36,45.81,75c-12.22,1.18-23.93,4.62-35.62,8.15a28.81,28.81,0,0,1-4.56,1.09c-2.87.38-4-.6-3.68-3.42A16.35,16.35,0,0,1,3.85,75c3.4-6.06,8.4-10.84,13.59-15.31C25.16,53,33.17,46.67,41,40.13a27.41,27.41,0,0,0,3-3.62c-1.32-1-2.5-2.3-4-2.86C34.86,31.7,29.55,30,24.3,28.19a39.76,39.76,0,0,1-3.95-1.9c0-.26.08-.52.13-.79,1.2,0,2.41-.08,3.6,0,6.19.47,12.37,1.25,18.57,1.4,7.41.17,14.84-.21,22.26-.32a25.61,25.61,0,0,1,4.47.16q3.63.57,1.37,3.53a20.47,20.47,0,0,1-3.69,3.86c-9,6.86-18,13.61-26.95,20.45q-7.9,6-15.71,12.24a24.65,24.65,0,0,0-2.64,2.84c.18.25.35.51.53.77"/>
  <path fill="#d51d4f" d="M131.16,65.26H120.87c.76-4,1.48-7.93,2.21-11.82.36-2,.83-3.91,1.07-5.89.28-2.35-1-3.46-3.31-3.17A5.64,5.64,0,0,0,115.92,49c-1,5.38-2.06,10.76-3.1,16.22H101.33c.51-2.86,1-5.57,1.49-8.27,1.25-6.59,2.57-13.16,3.76-19.76.27-1.51.9-2,2.4-2,3.06.1,6.12,0,9.34,0-.08,1.16-.13,2.11-.2,3.12,11-5.24,13.37-5.09,18.18,1.29.76-.62,1.51-1.24,2.29-1.83A14,14,0,0,1,149.84,35c3.41.58,5.64,2.83,5.51,6.29a69.9,69.9,0,0,1-1.24,9.3c-.77,4.43-1.64,8.84-2.56,13.23-.12.59-.81,1.49-1.25,1.5-3.62.13-7.25.07-11.09.07,1-5.52,2.06-10.76,3-16,.64-3.48.27-4.52-1.64-4.92a5.65,5.65,0,0,0-6.2,4.08c-1,5.25-2,10.51-3,15.76,0,.28-.14.55-.26,1"/>
</svg>''';

/// Amhara Bank - Exact Inkscape Vector from public/logos/amhara_bank.svg
const String _kAmharaSvg = '''<svg width="512" height="512" viewBox="0 0 135.47 135.47" xmlns="http://www.w3.org/2000/svg">
  <g transform="matrix(0.0132 0 0 0.0132 0.67 -0.67)" fill="#0c63a4">
    <path d="M 5000,500 C 2514,500 500,2514 500,5000 500,7486 2514,9500 5000,9500 7486,9500 9500,7486 9500,5000 9500,2514 7486,5000 5000,500 Z m 0,1200 c 1822,0 3300,1478 3300,3300 0,1822 -1478,3300 -3300,3300 -1822,0 -3300,-1478 -3300,-3300 0,-1822 1478,-3300 3300,-3300 z"/>
    <path fill="#f59e0b" d="m 4200,2800 1600,0 0,4400 -1600,0 z"/>
  </g>
</svg>''';
