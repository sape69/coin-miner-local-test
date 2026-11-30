
const Map<String, String> whitepaperEn = {
  'pageTitle': 'WHITE PAPER',
  'communityToken': '🐾 SOLANA COMMUNITY TOKEN 🐾',
  'whitePaper': 'WHITE PAPER',
  'version': 'Version 1.0',

  '01_title': 'Executive Summary',
  '01_text':
      'Stelluriini is a community-driven digital project built around Stella, a curious cat representing creativity, community and exploration. STL is the project token on the Solana blockchain. The Stelluriini application combines Stella branding, mining-style reward mechanics, daily activities and information about the STL ecosystem.',

  '02_title': 'Vision',
  '02_text':
      'The vision of Stelluriini is to create a recognizable and community-focused digital ecosystem where Stella is at the center of the experience.',
  '02_b1': 'Build a strong and recognizable Stella identity.',
  '02_b2': 'Create engaging applications and digital experiences.',
  '02_b3': 'Grow an active and welcoming community.',
  '02_b4':
      'Develop useful and entertaining STL ecosystem features.',
  '02_b5':
      'Explore games, applications and future Solana integrations.',

  '03_title': 'What is Stelluriini?',
  '03_text':
      'Stelluriini is more than a token name. It is a project identity built around Stella and a community-oriented digital experience.',
  '03_f1_title': 'Stella',
  '03_f1_desc':
      'The visual mascot and recognizable identity of the project.',
  '03_f2_title': 'STL',
  '03_f2_desc':
      'The Stelluriini token associated with the Solana ecosystem.',
  '03_f3_title': 'Application',
  '03_f3_desc':
      'A mobile experience containing mining-style rewards, daily activities and project information.',
  '03_f4_title': 'Community',
  '03_f4_desc':
      'A community-focused environment where future features can be developed together.',

  '04_title': 'Stella',
  '04_heading': 'Stella is the heart of Stelluriini.',
  '04_text':
      'Stella represents curiosity, friendliness and exploration. Her role is to make the Stelluriini experience recognizable while providing a consistent identity for the application, community and future ecosystem.',

  '05_title': 'STL Token',
  '05_name': 'Token Name',
  '05_symbol': 'Symbol',
  '05_blockchain': 'Blockchain',
  '05_supply': 'Total Supply',
  '05_decimals': 'Decimals',
  '05_mint': 'Mint Address',

  '06_title': 'Tokenomics',
  '06_text':
      'The planned STL allocation is designed to support community rewards, liquidity, ecosystem growth, development and marketing.',
  '06_a1': 'Community & Rewards',
  '06_a2': 'Liquidity',
  '06_a3': 'Ecosystem',
  '06_a4': 'Development',
  '06_a5': 'Marketing',
  '06_total': 'Total allocation: 17 602 539 062 STL',

  '07_title': 'Stella Mining',
  '07_text':
      'The Stelluriini application includes a mining-style reward system. It is an in-app progression mechanic where users accumulate virtual STL points during a mining cycle. These points are virtual in-app points, not STL tokens on the Solana blockchain. They are not automatically transferable or withdrawable as cryptocurrency. Watching advertisements does not directly award STL tokens.',
  '07_f1_title': 'Hash Rate',
  '07_f1_desc':
      'A user hash rate determines the rate at which virtual in-app mining points accumulate.',
  '07_f2_title': 'Mining Cycle',
  '07_f2_desc':
      'A mining cycle runs for a defined period before its accumulated virtual reward can be claimed in the application.',
  '07_f3_title': 'Reward Calculation',
  '07_f3_desc':
      'The virtual in-app reward is calculated from hash rate and elapsed mining time. It does not represent an automatic blockchain token payment.',
  '07_f4_title': 'Locked Mining Rate',
  '07_f4_desc':
      'The hash rate used by an active mining cycle is kept stable during that cycle.',

  '08_title': 'Daily Bonus',
  '08_text':
      'The Daily Bonus encourages regular participation in the Stelluriini application. A successful daily check-in can increase the user hash rate and contribute to a consecutive daily streak.',
  '08_b1':
      'Daily check-in is limited to one successful claim per day.',
  '08_b2':
      'A consecutive streak can be maintained by returning on following days.',
  '08_b3':
      'The bonus affects the user hash rate used for future mining cycles.',

  '09_title': 'Stella Power Boost',
  '09_text':
      'The Stella Power Boost system provides an additional hash-rate bonus. Rewarded advertisements may unlock or authorize in-app mining features and Power Boosts, but watching an advertisement does not directly award STL tokens. The application also offers Premium and Premium Plus subscriptions with different benefits.',
  '09_f1_title': 'Rewarded Ads',
  '09_f1_desc':
      'Rewarded advertisements may unlock or authorize in-app mining features and Power Boosts. They do not directly award STL tokens.',
  '09_f2_title': 'Power Boost Duration',
  '09_f2_desc':
      'Power Boost lasts 4 hours for regular users and Premium subscribers. Premium Plus subscribers receive a 24-hour Power Boost.',
  '09_f3_title': 'Premium Subscriptions',
  '09_f3_desc':
      'Premium removes advertisements. Premium Plus includes automatic mining cycle starts after the previous cycle ends and automatic Power Boost activation.',

  '10_title': 'Application Architecture',
  '10_text':
      'The Stelluriini application is designed around a mobile client and server-side services that handle authenticated reward operations and transaction history.',
  '10_b1_title': 'Flutter Application',
  '10_b1_desc':
      'User interface, Stella experience, mining dashboard and project information.',
  '10_b2_title': 'Firebase Services',
  '10_b2_desc':
      'Authentication, Firestore data and server-side Cloud Functions.',
  '10_b3_title': 'Server-Side Validation',
  '10_b3_desc':
      'Reward limits, cooldowns, duplicate protection and authenticated operations.',
  '10_b4_title': 'Solana / STL',
  '10_b4_desc':
      'The Stelluriini token exists as an asset on the Solana blockchain.',

  '11_title': 'Transaction History',
  '11_text':
      'The application provides a transaction history view where recorded reward activity can be displayed to the user.',
  '11_b1': 'Mining reward activity.',
  '11_b2': 'Daily reward activity.',
  '11_b3': 'Rewarded advertisement activity.',
  '11_b4': 'Balance after a recorded reward.',
  '11_b5': 'Transaction date and activity type.',

  '12_title': 'Security & Anti-Abuse',
  '12_text':
      'The Stelluriini application uses server-side validation to reduce manipulation of reward operations. The STL token authority settings are also an important part of project transparency: the Mint Authority and Freeze Authority have been revoked, while the Update Authority remains active for metadata updates.',
  '12_f1_title': 'Authentication',
  '12_f1_desc':
      'Reward operations require an authenticated user session.',
  '12_f2_title': 'Duplicate Protection',
  '12_f2_desc':
      'Reward transactions can be protected against repeated processing.',
  '12_f3_title': 'Rate Limits',
  '12_f3_desc':
      'Daily limits and cooldown periods help reduce automated abuse.',
  '12_f4_title': 'Reward Validation',
  '12_f4_desc':
      'Server-side logic validates important reward conditions before recording them.',

  '13_title': 'Community',
  '13_text':
      'Community participation is an important part of the Stelluriini vision. The project aims to develop an environment where users can follow progress, provide feedback and participate in future ecosystem activities.',
  '13_b1':
      'Community feedback can influence future development.',
  '13_b2':
      'Future community features may expand the role of STL.',
  '13_b3':
      'Transparency is intended to remain an important project principle.',

  '14_title': 'Future Ecosystem',
  '14_text':
      'The future Stelluriini ecosystem may expand beyond the current application. Potential directions include new Stella experiences, games, applications, community features and additional Solana integrations.',
  '14_f1_title': 'Stella Games',
  '14_f1_desc':
      'Explore games and interactive experiences featuring Stella.',
  '14_f2_title': 'New Applications',
  '14_f2_desc':
      'Develop additional digital products and services around the Stelluriini identity.',
  '14_f3_title': 'STL Integrations',
  '14_f3_desc':
      'Explore useful integrations involving STL and the Solana ecosystem.',
  '14_f4_title': 'Community Activities',
  '14_f4_desc':
      'Potential events, challenges and community-focused reward experiences.',

  '15_title': 'Roadmap',
  '15_p1_title': 'The Beginning',
  '15_p1_status': 'IN PROGRESS',
  '15_p1_desc':
      'Establish the Stelluriini identity, develop Stella branding, build the application and prepare STL information.',
  '15_p2_title': 'Community',
  '15_p2_status': 'PLANNED',
  '15_p2_desc':
      'Grow the community, improve language support, develop daily activities and community features.',
  '15_p3_title': 'STL Ecosystem',
  '15_p3_status': 'FUTURE',
  '15_p3_desc':
      'Expand STL ecosystem functionality, blockchain information, statistics and additional Stelluriini features.',
  '15_p4_title': 'The Future',
  '15_p4_status': 'FUTURE',
  '15_p4_desc':
      'Continue ecosystem development, introduce new Stella experiences and explore new possibilities for STL.',

  '16_title': 'Transparency',
  '16_text':
      'Stelluriini aims to clearly distinguish existing functionality from future plans. The project documentation is intended to describe the current state of the project and its planned direction as accurately as possible.',
  '16_b1': 'The STL total supply is documented.',
  '16_b2': 'The token allocation structure is documented.',
  '16_b3':
      'The current application functionality is described separately from future plans.',
  '16_b4':
      'Roadmap priorities may change as development continues.',

  '17_title': 'Risks & Limitations',
  '17_text':
      'Digital assets and software projects involve technical, market, regulatory and operational risks. Users should understand these risks before interacting with any blockchain-based asset or application.',
  '17_b1': 'Cryptocurrency markets can be highly volatile.',
  '17_b2':
      'Blockchain transactions may involve irreversible actions.',
  '17_b3':
      'Software may contain bugs or technical limitations.',
  '17_b4':
      'Blockchain and regulatory environments may change.',
  '17_b5': 'Future roadmap items are not guaranteed.',
  '17_b6':
      'In-app virtual rewards should not be interpreted as guaranteed financial returns.',

  '18_title': '18 • DISCLAIMER',
  '18_text':
      'Stelluriini and STL are presented as a community-driven digital project. Information in this document is provided for informational purposes only and does not constitute financial, investment, legal or tax advice.',
  '18_text2':
      'Virtual points displayed in the application should not be interpreted as guaranteed cryptocurrency value or guaranteed financial returns.',

  '19_title': 'Official Information',
  '19_text':
      'The official Stelluriini application should be used together with verified project information. Always verify token addresses before interacting with blockchain assets.',
  '19_mint': 'STELLURIINI MINT',

  'closing': '🐱 Stella is just getting started.',
  'closingSub': 'Community • Curiosity • Creativity • Solana',
  'footer': '🐾 STELLA • STELLURIINI • STL • SOLANA 🐾',
  'footerSupply': '17 602 539 062 STL',
  'footerVersion': 'WHITE PAPER v1.0',
};
