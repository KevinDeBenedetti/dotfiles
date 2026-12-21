# Changelog

## [0.26.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.25.3...v0.26.0) (2026-12-21)


### Features

* **agents:** version the dev-ports convention with a port per worktree ([50c8db6](https://github.com/KevinDeBenedetti/dotfiles/commit/50c8db67e6c9da1bb41d50ca9219f59037fba0c3)), closes [#205](https://github.com/KevinDeBenedetti/dotfiles/issues/205)
* **iterm2:** add the iTerm2 profile with Catppuccin colours ([c6fe156](https://github.com/KevinDeBenedetti/dotfiles/commit/c6fe156c30a9f940c93715458b0e1a1cc7c8c863))

## [0.25.3](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.25.2...v0.25.3) (2026-12-20)


### Bug Fixes

* **claude:** let sandboxed sessions write the dotfiles checkout ([e6a316e](https://github.com/KevinDeBenedetti/dotfiles/commit/e6a316efe2b2a4bdff67db1f2a84a3cb59f176ff)), closes [#297](https://github.com/KevinDeBenedetti/dotfiles/issues/297)
* **claude:** refuse a tag pushed by its short name in git-guard ([487e55e](https://github.com/KevinDeBenedetti/dotfiles/commit/487e55e1fa4d975ec887deac004db470ee29248d)), closes [#333](https://github.com/KevinDeBenedetti/dotfiles/issues/333)
* **settings:** close the gaps of the fourth auto mode critique ([604e18a](https://github.com/KevinDeBenedetti/dotfiles/commit/604e18a4abba04fa2167682489b28248b188a6b3)), closes [#328](https://github.com/KevinDeBenedetti/dotfiles/issues/328)
* **settings:** close the gaps of the second auto mode critique ([c273c67](https://github.com/KevinDeBenedetti/dotfiles/commit/c273c67f4048de41e8101040f16f0f7cda161b3f)), closes [#324](https://github.com/KevinDeBenedetti/dotfiles/issues/324)
* **settings:** close the gaps of the third auto mode critique ([86b46c1](https://github.com/KevinDeBenedetti/dotfiles/commit/86b46c1f52d1645a0b64bcdbc343834ccae2c7fd)), closes [#326](https://github.com/KevinDeBenedetti/dotfiles/issues/326)
* **settings:** close the last auto mode gaps ([b55eedd](https://github.com/KevinDeBenedetti/dotfiles/commit/b55eedd7ad87bb157b7a14807d6662cd937a407a)), closes [#331](https://github.com/KevinDeBenedetti/dotfiles/issues/331)
* **settings:** let the issue rule cover every gh issue edit of the skills ([0364b08](https://github.com/KevinDeBenedetti/dotfiles/commit/0364b080bf63a9fc617749ef20fd3eb964a6ed9b)), closes [#318](https://github.com/KevinDeBenedetti/dotfiles/issues/318)
* **settings:** stop auto mode from pushing a shared branch ([8a01b42](https://github.com/KevinDeBenedetti/dotfiles/commit/8a01b425855d07a26feb29c4a265f9d441600fba)), closes [#318](https://github.com/KevinDeBenedetti/dotfiles/issues/318)

## [0.25.2](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.25.1...v0.25.2) (2026-12-17)


### Bug Fixes

* **debian:** set DEBIAN_FRONTEND in apt_install whatever $SUDO holds ([3a400be](https://github.com/KevinDeBenedetti/dotfiles/commit/3a400be1306c77cbbba99ebc9afbfaa4b6801285)), closes [#314](https://github.com/KevinDeBenedetti/dotfiles/issues/314)

## [0.25.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.25.0...v0.25.1) (2026-12-17)


### Bug Fixes

* **deps:** refresh the pinned SHA-256 of helm ([3cd3e8e](https://github.com/KevinDeBenedetti/dotfiles/commit/3cd3e8e5cee10d06e7b34bb407c71d0c37a688b8)), closes [#298](https://github.com/KevinDeBenedetti/dotfiles/issues/298)
* **deps:** refresh the pinned SHA-256 of proto and k9s ([94e15e5](https://github.com/KevinDeBenedetti/dotfiles/commit/94e15e50db9a24a82bf9a57d6f967f4c288cc7a4)), closes [#249](https://github.com/KevinDeBenedetti/dotfiles/issues/249)
* **hooks:** catch an approval split by a line continuation before the review subcommand ([3b0ae46](https://github.com/KevinDeBenedetti/dotfiles/commit/3b0ae46796ae7821e95a6b6f8a2f0ce9b179062b)), closes [#273](https://github.com/KevinDeBenedetti/dotfiles/issues/273)
* **hooks:** refuse pull request approvals in the git guard ([4bc2c34](https://github.com/KevinDeBenedetti/dotfiles/commit/4bc2c34d6b87136ecb018abe3b11c0d307677ddb)), closes [#273](https://github.com/KevinDeBenedetti/dotfiles/issues/273)
* **settings:** tell auto mode that agents commit, push and open pull requests ([41e9ce0](https://github.com/KevinDeBenedetti/dotfiles/commit/41e9ce003372a165ae6a4cd996c0e2e260bc21ff)), closes [#296](https://github.com/KevinDeBenedetti/dotfiles/issues/296)

## [0.25.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.24.0...v0.25.0) (2026-12-17)


### Features

* **agents:** let agents commit, push and open the pull request in the rules and docs ([852ab77](https://github.com/KevinDeBenedetti/dotfiles/commit/852ab773123dd02b751ee5db96eabdddd85f7d33)), closes [#264](https://github.com/KevinDeBenedetti/dotfiles/issues/264) [#268](https://github.com/KevinDeBenedetti/dotfiles/issues/268)
* **agents:** never work on or target a generated session branch ([799a5de](https://github.com/KevinDeBenedetti/dotfiles/commit/799a5deec5d46585152985c1793f96d5759a2ec2)), closes [#264](https://github.com/KevinDeBenedetti/dotfiles/issues/264)
* **agents:** sign agent commits with a signing-only key of their own ([86dc590](https://github.com/KevinDeBenedetti/dotfiles/commit/86dc5909b8104bf37da3ad384b74d6e1836999e6)), closes [#270](https://github.com/KevinDeBenedetti/dotfiles/issues/270)
* fewer auto mode interruptions and a review brief at hand-over ([17eab61](https://github.com/KevinDeBenedetti/dotfiles/commit/17eab6133953f37b2f2c54c1691b313cba35dccf)), closes [#253](https://github.com/KevinDeBenedetti/dotfiles/issues/253) [#254](https://github.com/KevinDeBenedetti/dotfiles/issues/254) [#255](https://github.com/KevinDeBenedetti/dotfiles/issues/255) [#256](https://github.com/KevinDeBenedetti/dotfiles/issues/256) [#257](https://github.com/KevinDeBenedetti/dotfiles/issues/257) [#258](https://github.com/KevinDeBenedetti/dotfiles/issues/258) [#251](https://github.com/KevinDeBenedetti/dotfiles/issues/251) [#252](https://github.com/KevinDeBenedetti/dotfiles/issues/252) [#250](https://github.com/KevinDeBenedetti/dotfiles/issues/250)
* guard shell commands against secret files and point worktree sessions to their skill ([650523a](https://github.com/KevinDeBenedetti/dotfiles/commit/650523afed1ed88f2b3180a73f361e1cb4e4442d)), closes [#191](https://github.com/KevinDeBenedetti/dotfiles/issues/191) [#206](https://github.com/KevinDeBenedetti/dotfiles/issues/206) [#210](https://github.com/KevinDeBenedetti/dotfiles/issues/210) [#211](https://github.com/KevinDeBenedetti/dotfiles/issues/211) [#212](https://github.com/KevinDeBenedetti/dotfiles/issues/212) [#226](https://github.com/KevinDeBenedetti/dotfiles/issues/226) [#227](https://github.com/KevinDeBenedetti/dotfiles/issues/227) [#228](https://github.com/KevinDeBenedetti/dotfiles/issues/228)
* **hooks:** check Conventional Commits at the commit-msg stage ([0ad8ee2](https://github.com/KevinDeBenedetti/dotfiles/commit/0ad8ee2d4f7b107fd8109d473549e08b60b11c7e)), closes [#269](https://github.com/KevinDeBenedetti/dotfiles/issues/269)
* **settings:** ask before gh api only when it writes, and before gh auth status ([e1ebf28](https://github.com/KevinDeBenedetti/dotfiles/commit/e1ebf2874273ed83f5adeea756b1efaedcb64a54))
* **settings:** let agents commit and push their own branch, never merge ([3cbff2d](https://github.com/KevinDeBenedetti/dotfiles/commit/3cbff2dce045fffba80c65e0831078ce94781013)), closes [#266](https://github.com/KevinDeBenedetti/dotfiles/issues/266)
* **settings:** make Fable the default advisor of every new session ([6211ff5](https://github.com/KevinDeBenedetti/dotfiles/commit/6211ff5c36bc3e7ec224eb468fe6cd06f9c4f954)), closes [#272](https://github.com/KevinDeBenedetti/dotfiles/issues/272)
* **skills:** let the agent commit, push and open the pull request itself ([2d30f9d](https://github.com/KevinDeBenedetti/dotfiles/commit/2d30f9dfa6849a1aee2c063a4fb2538a57692bd6)), closes [#267](https://github.com/KevinDeBenedetti/dotfiles/issues/267) [#282](https://github.com/KevinDeBenedetti/dotfiles/issues/282) [#264](https://github.com/KevinDeBenedetti/dotfiles/issues/264)
* **skills:** organize issues as features, user stories and tasks ([3e998a6](https://github.com/KevinDeBenedetti/dotfiles/commit/3e998a6715b58daf2e84edf4a1b08ced6c5a293c))
* **terminal:** add Catppuccin Terminal.app profiles ([1f9b081](https://github.com/KevinDeBenedetti/dotfiles/commit/1f9b08152db0f3aa7309790afaec795bdd03b023))
* **zsh:** add a Starship prompt with the kube context ([dcc839a](https://github.com/KevinDeBenedetti/dotfiles/commit/dcc839afb94cf4552373a132002f160f4c859110))


### Bug Fixes

* **shell:** keep the wt helpers in the shell snapshot of the chat ([e38a3ce](https://github.com/KevinDeBenedetti/dotfiles/commit/e38a3ce6d354872786d4fa7acde848531b4e705b)), closes [#234](https://github.com/KevinDeBenedetti/dotfiles/issues/234)
* **shell:** let wt rm remove a clean worktree whose submodules are checked out ([6972bbe](https://github.com/KevinDeBenedetti/dotfiles/commit/6972bbe2c2940c3871e4116b0f504266f3317dde)), closes [#235](https://github.com/KevinDeBenedetti/dotfiles/issues/235)
* **terminal:** import the profiles through defaults while Terminal.app is quit ([275fe85](https://github.com/KevinDeBenedetti/dotfiles/commit/275fe85b58aec44a52881d6d5ee1b4c26196d96c))

## [0.24.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.23.0...v0.24.0) (2026-12-03)


### Features

* add the worktree workflow with wt, linked env files, a skill and docs ([5bc64bb](https://github.com/KevinDeBenedetti/dotfiles/commit/5bc64bbdf2284f9a90fbcb890f513af58b7f3f90)), closes [#188](https://github.com/KevinDeBenedetti/dotfiles/issues/188) [#198](https://github.com/KevinDeBenedetti/dotfiles/issues/198) [#199](https://github.com/KevinDeBenedetti/dotfiles/issues/199) [#200](https://github.com/KevinDeBenedetti/dotfiles/issues/200) [#201](https://github.com/KevinDeBenedetti/dotfiles/issues/201) [#202](https://github.com/KevinDeBenedetti/dotfiles/issues/202) [#203](https://github.com/KevinDeBenedetti/dotfiles/issues/203) [#204](https://github.com/KevinDeBenedetti/dotfiles/issues/204)

## [0.23.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.22.0...v0.23.0) (2026-12-03)


### Features

* default OpenCode to Anthropic and deny secret home paths in its shell ([2fdb743](https://github.com/KevinDeBenedetti/dotfiles/commit/2fdb743eb199417f9c65be127ace058c39fecca6)), closes [#187](https://github.com/KevinDeBenedetti/dotfiles/issues/187) [#189](https://github.com/KevinDeBenedetti/dotfiles/issues/189)
* **ghostty:** add the Ghostty terminal config with its font and theme ([1a00d87](https://github.com/KevinDeBenedetti/dotfiles/commit/1a00d87db3e6ff84a25da09481834224e836559a))
* **hooks:** rewrite agent shell commands through rtk in every tool ([27860f5](https://github.com/KevinDeBenedetti/dotfiles/commit/27860f5d93320af1f6265b503b6acbcc3da645e9))

## [0.22.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.21.0...v0.22.0) (2026-12-01)


### Features

* generate the denied commands and the commands to confirm of the agent guardrails ([4fab666](https://github.com/KevinDeBenedetti/dotfiles/commit/4fab666415d18d5d33105d62604b328f82a07bf5)), closes [#174](https://github.com/KevinDeBenedetti/dotfiles/issues/174) [#175](https://github.com/KevinDeBenedetti/dotfiles/issues/175) [#184](https://github.com/KevinDeBenedetti/dotfiles/issues/184)
* run the macOS install in CI, follow the pinned sums with Renovate and link .zshrc ([607f454](https://github.com/KevinDeBenedetti/dotfiles/commit/607f4547a343bd42c8a1594459aab574cb415a59)), closes [#155](https://github.com/KevinDeBenedetti/dotfiles/issues/155) [#156](https://github.com/KevinDeBenedetti/dotfiles/issues/156) [#157](https://github.com/KevinDeBenedetti/dotfiles/issues/157) [#158](https://github.com/KevinDeBenedetti/dotfiles/issues/158) [#159](https://github.com/KevinDeBenedetti/dotfiles/issues/159) [#160](https://github.com/KevinDeBenedetti/dotfiles/issues/160) [#161](https://github.com/KevinDeBenedetti/dotfiles/issues/161) [#162](https://github.com/KevinDeBenedetti/dotfiles/issues/162) [#164](https://github.com/KevinDeBenedetti/dotfiles/issues/164) [#165](https://github.com/KevinDeBenedetti/dotfiles/issues/165) [#166](https://github.com/KevinDeBenedetti/dotfiles/issues/166) [#167](https://github.com/KevinDeBenedetti/dotfiles/issues/167) [#173](https://github.com/KevinDeBenedetti/dotfiles/issues/173)


### Bug Fixes

* drop the deprecated arc cask and read the Renovate regexes with Perl in the tests ([5cf0ff7](https://github.com/KevinDeBenedetti/dotfiles/commit/5cf0ff7eb7945225ae02fdd61aef611e188e90fb))
* install kubectl from the Kubernetes package CDN ([fd23179](https://github.com/KevinDeBenedetti/dotfiles/commit/fd231796d8a400212b8be0cc06ef2ea2c3b87e19))
* **settings:** drop one-off allow rules and put the hook deny messages in English ([25ebc85](https://github.com/KevinDeBenedetti/dotfiles/commit/25ebc85639618b021f73423e251fe1a7e4d0b040)), closes [#92](https://github.com/KevinDeBenedetti/dotfiles/issues/92) [#105](https://github.com/KevinDeBenedetti/dotfiles/issues/105)

## [0.21.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.20.0...v0.21.0) (2026-11-30)


### Features

* **settings:** keep co-authors, session links and tool names out of commits ([ca80245](https://github.com/KevinDeBenedetti/dotfiles/commit/ca80245b0ef7120b3fa45db15ef450dbaf7d1ec2))

## [0.20.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.19.0...v0.20.0) (2026-11-27)


### Features

* **skills:** own the engineering skills and turn the commands into skills ([4c04825](https://github.com/KevinDeBenedetti/dotfiles/commit/4c04825a6fd455f530d72aa5257ac5efbaaaa36c))
* **skills:** read the agent docs from .agents/, docs/agents/ as a fallback ([81ae7ff](https://github.com/KevinDeBenedetti/dotfiles/commit/81ae7ff305c2b699b394802d39e1c333d9a83390))


### Bug Fixes

* **docs:** point the issue tracker links to .agents/ ([2d36354](https://github.com/KevinDeBenedetti/dotfiles/commit/2d363541c9ec7ccfea55921376115a0f8a39e2b6))
* **project-board:** read every page of deliveries a report covers ([d31efce](https://github.com/KevinDeBenedetti/dotfiles/commit/d31efce61c0f0e0aae7f62c15b2903b194997d52)), closes [#145](https://github.com/KevinDeBenedetti/dotfiles/issues/145) [#146](https://github.com/KevinDeBenedetti/dotfiles/issues/146)
* report board failures since the last report and gate the Worker deploy on CI ([c446018](https://github.com/KevinDeBenedetti/dotfiles/commit/c446018b532d35d166b11c105b1ee8250ba35c40)), closes [#137](https://github.com/KevinDeBenedetti/dotfiles/issues/137) [#138](https://github.com/KevinDeBenedetti/dotfiles/issues/138) [#139](https://github.com/KevinDeBenedetti/dotfiles/issues/139) [#142](https://github.com/KevinDeBenedetti/dotfiles/issues/142)

## [0.19.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.18.0...v0.19.0) (2026-11-25)


### ⚠ BREAKING CHANGES

* init.sh no longer accepts -r, which removed nothing; drop it from your calls.

### Features

* pin the bootstrap to a release and keep the board in step on its own ([6638d6d](https://github.com/KevinDeBenedetti/dotfiles/commit/6638d6d1a3b4eed131628fea591d512bb579cac0)), closes [#123](https://github.com/KevinDeBenedetti/dotfiles/issues/123) [#124](https://github.com/KevinDeBenedetti/dotfiles/issues/124) [#125](https://github.com/KevinDeBenedetti/dotfiles/issues/125) [#126](https://github.com/KevinDeBenedetti/dotfiles/issues/126) [#127](https://github.com/KevinDeBenedetti/dotfiles/issues/127) [#128](https://github.com/KevinDeBenedetti/dotfiles/issues/128) [#129](https://github.com/KevinDeBenedetti/dotfiles/issues/129) [#130](https://github.com/KevinDeBenedetti/dotfiles/issues/130) [#131](https://github.com/KevinDeBenedetti/dotfiles/issues/131) [#132](https://github.com/KevinDeBenedetti/dotfiles/issues/132) [#133](https://github.com/KevinDeBenedetti/dotfiles/issues/133) [#134](https://github.com/KevinDeBenedetti/dotfiles/issues/134) [#135](https://github.com/KevinDeBenedetti/dotfiles/issues/135)


### Bug Fixes

* **security:** keep the SSH port read from aborting a first run ([6b566ae](https://github.com/KevinDeBenedetti/dotfiles/commit/6b566aeb7cd0300fe0bfbd7cb61d76ef3eb1803b))

## [0.18.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.17.1...v0.18.0) (2026-11-24)


### Features

* **claude:** rename the app's generated session branch after the work ([40c0866](https://github.com/KevinDeBenedetti/dotfiles/commit/40c0866338e96d7f4476cde4848e0a09728913ef))

## [0.17.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.17.0...v0.17.1) (2026-11-23)


### Bug Fixes

* **claude:** drop the Claude Code footer from pull request descriptions ([e8d3212](https://github.com/KevinDeBenedetti/dotfiles/commit/e8d3212c44512d646106cd26c777b4898782afe2))

## [0.17.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.16.0...v0.17.0) (2026-11-23)


### Features

* done issues on the board, /new-issue, faster commit hooks and a gs alias ([6feeb1d](https://github.com/KevinDeBenedetti/dotfiles/commit/6feeb1dc26de9206306ad751cedc024e0078b3f5)), closes [#106](https://github.com/KevinDeBenedetti/dotfiles/issues/106) [#107](https://github.com/KevinDeBenedetti/dotfiles/issues/107) [#108](https://github.com/KevinDeBenedetti/dotfiles/issues/108) [#109](https://github.com/KevinDeBenedetti/dotfiles/issues/109)
* **project-board:** set issue labels when a card is dragged on the board ([c634c18](https://github.com/KevinDeBenedetti/dotfiles/commit/c634c186813b20e139a697d55d087bb4d44bb08e))
* **project-board:** sync every repository with the board through a GitHub App ([157da70](https://github.com/KevinDeBenedetti/dotfiles/commit/157da70b398c70ddc4d3898a4ff8cf3f710ae34b))
* **skills:** hand git steps over as runnable commands, and sync the pull request ([c2eabe6](https://github.com/KevinDeBenedetti/dotfiles/commit/c2eabe655b063dae121b5f01ed99b1f946e19903))


### Bug Fixes

* harden setup re-runs, sync the agent guardrails, and close doc and CI gaps ([79bda08](https://github.com/KevinDeBenedetti/dotfiles/commit/79bda083d00013beee1447c662112867d948e2c6)), closes [#68](https://github.com/KevinDeBenedetti/dotfiles/issues/68) [#81](https://github.com/KevinDeBenedetti/dotfiles/issues/81) [#82](https://github.com/KevinDeBenedetti/dotfiles/issues/82) [#83](https://github.com/KevinDeBenedetti/dotfiles/issues/83) [#88](https://github.com/KevinDeBenedetti/dotfiles/issues/88) [#89](https://github.com/KevinDeBenedetti/dotfiles/issues/89) [#90](https://github.com/KevinDeBenedetti/dotfiles/issues/90) [#91](https://github.com/KevinDeBenedetti/dotfiles/issues/91) [#93](https://github.com/KevinDeBenedetti/dotfiles/issues/93) [#94](https://github.com/KevinDeBenedetti/dotfiles/issues/94) [#95](https://github.com/KevinDeBenedetti/dotfiles/issues/95) [#96](https://github.com/KevinDeBenedetti/dotfiles/issues/96) [#97](https://github.com/KevinDeBenedetti/dotfiles/issues/97) [#98](https://github.com/KevinDeBenedetti/dotfiles/issues/98) [#99](https://github.com/KevinDeBenedetti/dotfiles/issues/99) [#100](https://github.com/KevinDeBenedetti/dotfiles/issues/100) [#101](https://github.com/KevinDeBenedetti/dotfiles/issues/101) [#102](https://github.com/KevinDeBenedetti/dotfiles/issues/102)
* **project-stage:** match Stage options regardless of case, and list them when one is missing ([445b87f](https://github.com/KevinDeBenedetti/dotfiles/commit/445b87f56c0c571e054191e917b5747eafaac45b))
* stop the board from re-adding removed labels, and close three gaps ([12c34ae](https://github.com/KevinDeBenedetti/dotfiles/commit/12c34ae525c0bb22ab3bb59ba3c10c97efe6691d)), closes [#103](https://github.com/KevinDeBenedetti/dotfiles/issues/103) [#104](https://github.com/KevinDeBenedetti/dotfiles/issues/104) [#110](https://github.com/KevinDeBenedetti/dotfiles/issues/110) [#111](https://github.com/KevinDeBenedetti/dotfiles/issues/111)

## [0.16.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.15.0...v0.16.0) (2026-11-21)


### Features

* sync triage labels to a project board, and skip Fail2Ban on infra-managed nodes ([3e47a66](https://github.com/KevinDeBenedetti/dotfiles/commit/3e47a6614ee361e30ee0770bfc9ac7b169ed21ab)), closes [#54](https://github.com/KevinDeBenedetti/dotfiles/issues/54) [#57](https://github.com/KevinDeBenedetti/dotfiles/issues/57) [#60](https://github.com/KevinDeBenedetti/dotfiles/issues/60) [#72](https://github.com/KevinDeBenedetti/dotfiles/issues/72)

## [0.15.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.14.0...v0.15.0) (2026-11-21)


### Features

* **commands:** propose one grouped commit after a batch ([11cc18c](https://github.com/KevinDeBenedetti/dotfiles/commit/11cc18c759509a3ffb3261139d1a11713a36aaab)), closes [#73](https://github.com/KevinDeBenedetti/dotfiles/issues/73)


### Bug Fixes

* **debian:** keep root in AllowUsers while root login is the only way in ([7ac11d1](https://github.com/KevinDeBenedetti/dotfiles/commit/7ac11d16cc7f72e718f2984985c3213e582ef1c2)), closes [#50](https://github.com/KevinDeBenedetti/dotfiles/issues/50)
* **git:** drop the machine-specific credential helper from the tracked .gitconfig ([88243e7](https://github.com/KevinDeBenedetti/dotfiles/commit/88243e76ae5fa106a2adfc2fef38c98386477771)), closes [#61](https://github.com/KevinDeBenedetti/dotfiles/issues/61)
* second batch of audit findings ([b6d20db](https://github.com/KevinDeBenedetti/dotfiles/commit/b6d20dbe08672ff8dd679df58e84362d4480c97d)), closes [#53](https://github.com/KevinDeBenedetti/dotfiles/issues/53) [#55](https://github.com/KevinDeBenedetti/dotfiles/issues/55) [#56](https://github.com/KevinDeBenedetti/dotfiles/issues/56) [#58](https://github.com/KevinDeBenedetti/dotfiles/issues/58) [#67](https://github.com/KevinDeBenedetti/dotfiles/issues/67) [#69](https://github.com/KevinDeBenedetti/dotfiles/issues/69)

## [0.14.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.13.1...v0.14.0) (2026-11-20)


### Features

* **commands:** add /next-issue to work GitHub issues like /next-task works TODO.md ([b9ba5c0](https://github.com/KevinDeBenedetti/dotfiles/commit/b9ba5c0aaa2346adc7ae86e9442401c764427b07))
* **commands:** add a repository-wide /audit that files findings as issues ([f066a35](https://github.com/KevinDeBenedetti/dotfiles/commit/f066a35167a5839980cc1a3d2f562534d3af251a))


### Bug Fixes

* **claude:** let gh verify TLS in the sandbox so /next-issue can reach GitHub ([b5fdb74](https://github.com/KevinDeBenedetti/dotfiles/commit/b5fdb7422dc1744f48a01a87f7d15a75db54f992))
* **debian:** report a missing gpg in install_apt_key instead of a fingerprint mismatch ([c6b3241](https://github.com/KevinDeBenedetti/dotfiles/commit/c6b3241da7caa58fd6f26d5813e25223fae3d1f6)), closes [#44](https://github.com/KevinDeBenedetti/dotfiles/issues/44)
* **hooks:** skip skill hints for owner-run app bash commands ([d13f09e](https://github.com/KevinDeBenedetti/dotfiles/commit/d13f09e48b55dd9ef565f177d4bfc6d79b808329))

## [0.13.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.13.0...v0.13.1) (2026-11-19)


### Bug Fixes

* **debian:** install kubectl from a supported channel, standalone-safe and Docker-tested ([c701d31](https://github.com/KevinDeBenedetti/dotfiles/commit/c701d3115c339bd797f1f74708951c98c2e2bc7d))

## [0.13.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.12.0...v0.13.0) (2026-11-18)


### Features

* **hooks:** add skill-context and skill-router hooks for enhanced skill management ([49ac017](https://github.com/KevinDeBenedetti/dotfiles/commit/49ac0176c4fefca1ac5b1235612480b59ec81859))
* **tests:** enhance testing for Homebrew and oh-my-zsh installation ([3ef9cb3](https://github.com/KevinDeBenedetti/dotfiles/commit/3ef9cb3e7e25a37493fcc1d054d0debaab7545dd))

## [0.12.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.11.0...v0.12.0) (2026-11-16)


### Features

* **debian, macos:** install oh-my-zsh and proto from pinned releases ([6de2274](https://github.com/KevinDeBenedetti/dotfiles/commit/6de22742ce9b1568d027aedd277652a31b5eedb9))

## [0.11.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.10.0...v0.11.0) (2026-11-15)


### Features

* **kubernetes:** install helm with pinned commit and SHA-256 verification ([f0de324](https://github.com/KevinDeBenedetti/dotfiles/commit/f0de3241da68af1c7a7b8c036cd1e7086810175a))

## [0.10.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.9.0...v0.10.0) (2026-11-13)


### Features

* **kubernetes:** skip kubectl installation on infra-managed nodes ([2e6cbb9](https://github.com/KevinDeBenedetti/dotfiles/commit/2e6cbb9b20a72c1882916810604b7f5d262ae74e))

## [0.9.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.8.0...v0.9.0) (2026-11-12)


### Features

* **crowdsec:** install CrowdSec from signed apt repo instead of remote script ([467ea3f](https://github.com/KevinDeBenedetti/dotfiles/commit/467ea3faa742af0830c8cc72026641d1530bacc0))
* **ssh:** improve SSH config for cross-platform compatibility ([29e292d](https://github.com/KevinDeBenedetti/dotfiles/commit/29e292d45651c22cf1ce69cdb665aa0da1068675))

## [0.8.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.7.0...v0.8.0) (2026-11-10)


### Features

* **skills:** add a guided /next-task manual mode with the manual-steps skill ([785d355](https://github.com/KevinDeBenedetti/dotfiles/commit/785d35598fe4961019fd4527b68566fa4d0897b9))

## [0.7.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.6.0...v0.7.0) (2026-11-10)


### Features

* **ci:** allow release-please-global bot for GitHub workflows updates ([2ac3d16](https://github.com/KevinDeBenedetti/dotfiles/commit/2ac3d16ff34f64400c24be257720f6b4e9016fc0))
* **hooks:** add a next-steps Stop hook and size limits to todo-md ([723a2a5](https://github.com/KevinDeBenedetti/dotfiles/commit/723a2a5802e5b80f8e9379b6b38b946084f829d4))
* **hooks:** read entire input before exit to prevent closed pipe errors ([3ec5a3b](https://github.com/KevinDeBenedetti/dotfiles/commit/3ec5a3b66bb31b136395328bc166909a6b244c6f))
* **settings:** add ECC_DISABLED_HOOKS env variable and update permissions for rtk commands ([061af68](https://github.com/KevinDeBenedetti/dotfiles/commit/061af68a37668043ee6c40a59d70977cdb1d023b))
* **settings:** update model to opus and add ECC_DISABLED_HOOKS env variable ([9d6ec2a](https://github.com/KevinDeBenedetti/dotfiles/commit/9d6ec2ad8a2aff2b280f9e11e546a455f9a232b7))
* **settings:** update settings and commands with new skill overrides and environment variables ([cf6df58](https://github.com/KevinDeBenedetti/dotfiles/commit/cf6df587dc47d55837511f7552fe18d1703919be))
* **settings:** update settings for VS Code and enhance SSH hardening script ([e70807c](https://github.com/KevinDeBenedetti/dotfiles/commit/e70807cc1e114d7521e49b0ccee475c041314344))
* **skills:** add todo-md skill and English-only next-task workflow ([97136b8](https://github.com/KevinDeBenedetti/dotfiles/commit/97136b8b29c8984761f0cf9a1260609416e766b9))

## [0.6.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.5.1...v0.6.0) (2026-10-24)


### Features

* **git:** add Git Credential Manager installation and configuration ([20f222f](https://github.com/KevinDeBenedetti/dotfiles/commit/20f222f2de6ea19fcc6c8b6b5b68e9540e736c93))

## [0.5.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.5.0...v0.5.1) (2026-10-19)


### Bug Fixes

* **agent-hooks:** catch wrapped and -c git/kubectl forms in guards ([4ac1ede](https://github.com/KevinDeBenedetti/dotfiles/commit/4ac1ede668e7a7f151dff8d6cd9905ee2b22c26c))

## [0.5.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.4.0...v0.5.0) (2026-10-18)


### Features

* **ai:** default git-aicommit to a tool-less claude backend ([295fa2d](https://github.com/KevinDeBenedetti/dotfiles/commit/295fa2ddb05ca12dcbd5cfbbb560393950a2d5e3))
* share agent skills across Claude Code, OpenCode and Copilot ([ffc9317](https://github.com/KevinDeBenedetti/dotfiles/commit/ffc9317dc8d2f1ca26f284f8fcc3e96620735958))


### Bug Fixes

* **claude:** deny explicit .env variants instead of blanket .env.* ([01e70e1](https://github.com/KevinDeBenedetti/dotfiles/commit/01e70e1b6be51b244424b83b61403df37f025438))
* **config/shell:** handle zsh globbing and clear search domains ([540a60a](https://github.com/KevinDeBenedetti/dotfiles/commit/540a60a008e8da85513a351f7b9ae7f6c022f954))

## [0.4.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.3.0...v0.4.0) (2026-08-07)


### Features

* **config:** add reproducible Ollama configuration and bootstrap scripts ([5662277](https://github.com/KevinDeBenedetti/dotfiles/commit/5662277541b0f53271097110c7e3e22b0020e019))

## [0.3.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.2.1...v0.3.0) (2026-08-05)


### Features

* **ai-tools:** introduce AI tool configuration and model selection logic ([7d8db2e](https://github.com/KevinDeBenedetti/dotfiles/commit/7d8db2efd951a3104a6914f1120d4a9bb712601a))

## [0.2.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.2.0...v0.2.1) (2026-07-04)


### Bug Fixes

* **config:** update glob patterns for file access ([0f5339b](https://github.com/KevinDeBenedetti/dotfiles/commit/0f5339bb144e122e486396e9c5801d003f4de710))

## [0.2.0](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.1.3...v0.2.0) (2026-07-03)


### ⚠ BREAKING CHANGES

* **ai-tools:** Add README.md and update git-aicommit script

### Features

* **ai:** add new `test-api` command for smoke-testing OpenAI-compatible APIs ([e9f5bb5](https://github.com/KevinDeBenedetti/dotfiles/commit/e9f5bb5159db1a779da88e2def81e29d1c428d0a))


### Bug Fixes

* **scripts/ai/git-aicommit:** update git commit message format ([6efe9f2](https://github.com/KevinDeBenedetti/dotfiles/commit/6efe9f2b54cfd863b33de9b5cfd4f8635b627181))


### Documentation

* **ai-tools:** Add README.md and update git-aicommit script ([9763b52](https://github.com/KevinDeBenedetti/dotfiles/commit/9763b5251951ebf75e115de138495cdd1668975f))

## [0.1.3](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.1.2...v0.1.3) (2026-06-29)


### Bug Fixes

* **docs:** update guide links to use markdown file extension ([5e9f1e8](https://github.com/KevinDeBenedetti/dotfiles/commit/5e9f1e8ba7e7b5e3f1318dcf901c2380fe21c7cc))

## [0.1.2](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.1.1...v0.1.2) (2026-06-29)


### Bug Fixes

* **tests:** add assertion for gitleaks hook in pre-commit stage ([9f94192](https://github.com/KevinDeBenedetti/dotfiles/commit/9f941922b235c0f77d39044289bbfe3885a53d2e))

## [0.1.1](https://github.com/KevinDeBenedetti/dotfiles/compare/v0.1.0...v0.1.1) (2026-06-19)


### Bug Fixes

* **debian:** create /etc/modules-load.d before writing k8s modules ([e24b812](https://github.com/KevinDeBenedetti/dotfiles/commit/e24b812b73ba4041bab8d8446371b273df2b6e33))

## 0.1.0 (2026-06-17)


### Features

* add claude settings & git ([1aec6be](https://github.com/KevinDeBenedetti/dotfiles/commit/1aec6bee56686a3c088d552d051cd42bfff6e9fc))
* add comprehensive documentation for Git, Oh My Zsh, Proto, Shell, SSH, VS Code, and Zsh configurations ([effe2da](https://github.com/KevinDeBenedetti/dotfiles/commit/effe2da1bc46ced418057fb1b1ba9907f2bc3d83))
* add Debian and macOS setup documentation ([92f3e0c](https://github.com/KevinDeBenedetti/dotfiles/commit/92f3e0c1f6752e52ac0636db51f10e0904c18c3f))
* add direnv to Zsh plugins and Homebrew installation ([10c04be](https://github.com/KevinDeBenedetti/dotfiles/commit/10c04be86e377a6bc6fb3ee9ba827b4b85e7ae73))
* add docker desktop and delete orbstack ([3e13eeb](https://github.com/KevinDeBenedetti/dotfiles/commit/3e13eeb74fa163dca0a1168c5391d2a4fa601e0c))
* add Google search approval settings to VS Code configuration ([a5833b3](https://github.com/KevinDeBenedetti/dotfiles/commit/a5833b301fa3eaf20fd3c4cfe32ca451c0532dcc))
* add initial VitePress configuration for documentation ([3622425](https://github.com/KevinDeBenedetti/dotfiles/commit/362242592a2d25c7e2aeb6a9980065395c1c855a))
* add link check to CI/CD workflow for documentation files ([be1941e](https://github.com/KevinDeBenedetti/dotfiles/commit/be1941ea7f3fc1a7cd7cb3d143bae458662a55d0))
* add locale configuration and Docker installation to setup script ([a98304e](https://github.com/KevinDeBenedetti/dotfiles/commit/a98304ea21df8a5625c97699983fe642f0fe7752))
* add macOS setup scripts and configurations ([8792c87](https://github.com/KevinDeBenedetti/dotfiles/commit/8792c87f00f3e06edc5dbeb8aa7c6a2fcb5f3a66))
* add MCP configuration for GitHub Copilot CLI and update symlink script and tests ([3e4b4e1](https://github.com/KevinDeBenedetti/dotfiles/commit/3e4b4e1ee44b968c9354e312caa5173e8879e942))
* add prek.toml for git hook configuration and linting setup ([91bc6cf](https://github.com/KevinDeBenedetti/dotfiles/commit/91bc6cf73253cfb30504ef6d6478dc09e547112c))
* add security profile installation and hardening scripts ([ed76515](https://github.com/KevinDeBenedetti/dotfiles/commit/ed76515e2483630eae49a479362c9fa9c9e1f197))
* add setup scripts for macOS and Debian environments ([9f27030](https://github.com/KevinDeBenedetti/dotfiles/commit/9f270305c1250cae6b941ac40d8d43aae94ac38b))
* add shadcn command configuration to MCP settings ([eef9693](https://github.com/KevinDeBenedetti/dotfiles/commit/eef96937b0ca373ed1a4e39350271abe58e80b0e))
* add SSH configuration file to manage connection settings ([0db079d](https://github.com/KevinDeBenedetti/dotfiles/commit/0db079dad75a82206a5869e336a549d253f2e0c0))
* add tests & docker alises & brewsuggest ([35bceca](https://github.com/KevinDeBenedetti/dotfiles/commit/35bcecab04b57249fe428a9cdee6fc3421b8edc8))
* add TODO list for MacOS cleanup tasks ([2999a14](https://github.com/KevinDeBenedetti/dotfiles/commit/2999a148c8c57537b881ba184f3d6296a5674f4f))
* add TODO sync workflow and update TODO list for macOS cleanup tasks ([89c3687](https://github.com/KevinDeBenedetti/dotfiles/commit/89c3687f0951802bd4107387697768347826cd4c))
* add user creation and logging helpers to setup scripts ([e5a11f6](https://github.com/KevinDeBenedetti/dotfiles/commit/e5a11f636e4d8822d4981f902aa8cc8c65f1d8ee))
* add VPN management functions and aliases, update documentation ([06e4486](https://github.com/KevinDeBenedetti/dotfiles/commit/06e44867484ae54e54157b7a6d75a848d698bbc4))
* Claude commit hook, release-please, and dotfiles improvements ([f82102b](https://github.com/KevinDeBenedetti/dotfiles/commit/f82102bbc8b8575bd3eb8a93cef2214a17ba95ef))
* claude config & ansible & terraform ([1bd3166](https://github.com/KevinDeBenedetti/dotfiles/commit/1bd316696d785262c5ee161215aa26e2a8624125))
* claude rules & config ([456988c](https://github.com/KevinDeBenedetti/dotfiles/commit/456988cbd8ff63d9958fc694d542a52b6057c82d))
* clean up env.sh by removing unused API key export and clarifying sourcing of env.local.sh ([abf4a99](https://github.com/KevinDeBenedetti/dotfiles/commit/abf4a9950f2f8eb0c3f8de16c6e5405ba9fd0698))
* disable VS Code auto-activating Python virtual environments in terminals ([1179165](https://github.com/KevinDeBenedetti/dotfiles/commit/11791651b902e32afdabe1355752715aa22eef91))
* enable documentation link check in CI/CD workflow ([69b5738](https://github.com/KevinDeBenedetti/dotfiles/commit/69b57389572c4c3dc35be1c17191f42cd8817ce3))
* enhance proto installation and configuration, add yarn support, and update documentation ([6ae7ebf](https://github.com/KevinDeBenedetti/dotfiles/commit/6ae7ebf9322e726454ad1adb816091dd98c2f504))
* enhance remote execution support by downloading dotfiles directly ([9766f89](https://github.com/KevinDeBenedetti/dotfiles/commit/9766f89ee0a2d659a2f7af27e8f1d19aee1572a1))
* enhance security setup with Docker installation and hardening scripts ([bd03c58](https://github.com/KevinDeBenedetti/dotfiles/commit/bd03c5826e0626a0b83a015254b2c33862eacdf0))
* enhance SSH config with keychain support and add new Docker aliases ([be84aa3](https://github.com/KevinDeBenedetti/dotfiles/commit/be84aa3034d2e7935ed768f04854ce71978f4eee))
* include additional SSH configuration from Colima ([2de8c77](https://github.com/KevinDeBenedetti/dotfiles/commit/2de8c7775fb2aef204b8a488d94d41a79c9135f8))
* inherit secrets for dispatch docs rebuild job in CI/CD workflow ([4f356e2](https://github.com/KevinDeBenedetti/dotfiles/commit/4f356e25204e849d98f55f392386c9dd3a0e1eac))
* **prek:** add purge-todo-done hook and update to v0.17.0 ([6b9d821](https://github.com/KevinDeBenedetti/dotfiles/commit/6b9d821db512198216c1d7a536c0670dee2b6a07))
* remove todo-tree configuration from VSCode settings ([7167269](https://github.com/KevinDeBenedetti/dotfiles/commit/7167269e39bd4b61b22883ebb7d94658060874e2))
* remove VitePress configuration file from documentation ([ed65cea](https://github.com/KevinDeBenedetti/dotfiles/commit/ed65ceab3e80b339d9bd854c8e882dedad6c17e6))
* **settings:** enable auto save for files in VSCode ([2eaf00b](https://github.com/KevinDeBenedetti/dotfiles/commit/2eaf00b3c8d7123f3df00a07497d6af70638dcee))
* update .prototools for Python version and enhance VSCode settings for explorer confirmations ([2b4e6ff](https://github.com/KevinDeBenedetti/dotfiles/commit/2b4e6ff8d9bc84ffa8681dd4a0c51332cdb0ae21))
* update CI/CD workflow with bot-check for pull requests and add renovate configuration ([cb4a538](https://github.com/KevinDeBenedetti/dotfiles/commit/cb4a538456394cfaad6e44e9396484ac3c98fa3f))
* update Homebrew setup scripts to include additional packages for development ([44b7cad](https://github.com/KevinDeBenedetti/dotfiles/commit/44b7cad862c0e19e3af5d76a2482d85a3e52b686))
* update Makefile and documentation for Lima VM support with Debian 13 ([7ba55b0](https://github.com/KevinDeBenedetti/dotfiles/commit/7ba55b0441ec134467880e3415786513ab37fc49))
* update oh-my-zsh installation to preserve existing zsh configuration ([ff76384](https://github.com/KevinDeBenedetti/dotfiles/commit/ff76384e76eb7f4dc7b9925282b19ac5212e3456))
* update Python settings in VSCode configuration ([0301eb2](https://github.com/KevinDeBenedetti/dotfiles/commit/0301eb292b3e165930c8b77d3db37904aae8ea93))
* update README with improved documentation structure and clarity ([add116a](https://github.com/KevinDeBenedetti/dotfiles/commit/add116a523e3a9bf4db6ab07d10975b5b7443f53))
* update README.md for improved structure and clarity ([fc94b42](https://github.com/KevinDeBenedetti/dotfiles/commit/fc94b42b9b14e79c435a76cff3f03f9bad3a6267))
* update TODO list and enhance Docker aliases for cleanup operations ([adb9e7b](https://github.com/KevinDeBenedetti/dotfiles/commit/adb9e7b8af77709dde86847aeec8798ca36fe612))
* update VS Code settings for command approval and enhance setup script with new cask ([7a03807](https://github.com/KevinDeBenedetti/dotfiles/commit/7a03807d52c7cbc94f37a9082de5d2e213b3589c))
* vscode settings for pre commit claude ([5efebba](https://github.com/KevinDeBenedetti/dotfiles/commit/5efebba44fc7a06b57bd3290e3a4e02c65b6f36e))


### Bug Fixes

* add colima to additional Homebrew CLI packages installation ([efafff2](https://github.com/KevinDeBenedetti/dotfiles/commit/efafff2400d2fe4b06b6e8f77d4e7ad5ab3270a7))
* **bootstrap:** clone to permanent ~/.dotfiles instead of mktemp ([f7a7755](https://github.com/KevinDeBenedetti/dotfiles/commit/f7a7755b399d5d650541e1c20faa8ade4f04a0ad))
* **ci-cd:** add pull-requests permission for security job ([861bc22](https://github.com/KevinDeBenedetti/dotfiles/commit/861bc2268f915ac51c6b09da2e9bc0e5803bdd32))
* **ci-cd:** correct workflow paths in CI/CD configuration ([cec38d5](https://github.com/KevinDeBenedetti/dotfiles/commit/cec38d5b2ab4aca7dcca308ee468e9ecbfcca39f))
* **ci:** provide required client-id and APP_PRIVATE_KEY to cd-docs workflow ([1e47c70](https://github.com/KevinDeBenedetti/dotfiles/commit/1e47c7040a457d4234c614c8f902dca3a5180795))
* ensure proper exit on directory change failure in setup-user.sh ([8a7936b](https://github.com/KevinDeBenedetti/dotfiles/commit/8a7936b279d1a507e7758d9b2f984dce2a55e861))
* errors ([e2ad3a2](https://github.com/KevinDeBenedetti/dotfiles/commit/e2ad3a28460e257d2e03b671f1c39a245bf79a8f))
* export color variables and improve randompass output assertions in tests ([06c5d25](https://github.com/KevinDeBenedetti/dotfiles/commit/06c5d25f1f3cc37b0ff8166a1016057f92f885d7))
* jobs & improvements ([4b1fa0e](https://github.com/KevinDeBenedetti/dotfiles/commit/4b1fa0efe56bf23027853193497423aa308a175a))
* orbstack ([b534692](https://github.com/KevinDeBenedetti/dotfiles/commit/b5346927dad25aa9941cf286bc5dc0e9a1fdf927))
* **release:** start versioning at 0.1.0 instead of 1.0.0 ([f33a617](https://github.com/KevinDeBenedetti/dotfiles/commit/f33a6172ba2a6353614641082fca513c54e02521))
* remove redundant sshd_config variable in SSH hardening script ([3b39c9f](https://github.com/KevinDeBenedetti/dotfiles/commit/3b39c9fc64bb9885dce65de7dcf5c2a7321b5bc8))
* remove yamllint from CI/CD workflow configuration ([b1844f6](https://github.com/KevinDeBenedetti/dotfiles/commit/b1844f6b937cad13727f4177ea68fccb6741bbc8))
* **security:** add gitleaks allowlist for curl-auth-user false positives ([d5da493](https://github.com/KevinDeBenedetti/dotfiles/commit/d5da493bb59d588d69b8d5bb5a0fb5c9cee131e1))
* suppress errors in randompass function while generating passwords ([1bbe513](https://github.com/KevinDeBenedetti/dotfiles/commit/1bbe51385a728a6d0ba55eec7257a59e2bb85fc4))
* update dispatch-docs workflow reference to cd-docs ([e82db3f](https://github.com/KevinDeBenedetti/dotfiles/commit/e82db3f7483ef87b5a2204bf517daa02bce117ea))
* update proto installation logic for non-interactive environments ([5792422](https://github.com/KevinDeBenedetti/dotfiles/commit/57924221208fd5ca545ef23ae94237c62ca715b7))
* update README and add macOS and Debian setup documentation ([b1b765c](https://github.com/KevinDeBenedetti/dotfiles/commit/b1b765cb347ab5694e954adf862bc747fbc65bc5))
* update variable scope and improve command substitution in shell functions ([c9ffd4f](https://github.com/KevinDeBenedetti/dotfiles/commit/c9ffd4f21c1430f4e4370c3b1a787dc94548bc27))
