local ADDON_NAME, FDJ = ...
FDJ = FDJ or _G.ForeverDungeonJournal_NS


































local TEXTS = {
    [1] = { enUS = "Increases healing done by up to {1} and damage done by up to {2} for all magical spells and effects.", deDE = "Erhöht durch sämtliche Zauber und magische Effekte verursachte Heilung um bis zu {1} und den verursachten Schaden um bis zu {2}.", frFR = "augmente les soins d’un maximum de {1} et les dégâts d’un maximum de {2} pour tous les sorts et effets magiques.", esES = "Aumenta hasta {1} p. la sanación realizada y hasta {2} p. el daño infligido con todos los hechizos y efectos mágicos.", itIT = "Aumenta fino a {1} la cura e fino a {2} i danni di tutti gli incantesimi e degli effetti magici.", ptBR = "aumenta em até {1} a cura realizada e em até {2} o dano causado para todos os feitiços e efeitos mágicos.", ruRU = "усиливает творимое исцеление максимум на {1} ед., а урон от магических эффектов и заклинаний – максимум на {2} ед.", koKR = "모든 마법 주문 및 효과에 의한 치유량이 최대 {1}만큼, 주문 공격력이 최대 {2}만큼 증가합니다.", zhCN = "使所有法术和魔法效果造成的治疗效果提高最多{1}点，伤害提高最多{2}点。", zhTW = "使所有法術和魔法效果造成的治療效果提高最多{1}點，傷害提高最多{2}點。" },
    [2] = { enUS = "Improves your chance to hit by {1}%.", deDE = "Verbessert Eure Trefferchance um {1}%.", frFR = "augmente vos chances de toucher de {1}%.", esES = "Mejora un {1}% tu probabilidad de golpear.", itIT = "Aumenta del {1}% la probabilità di colpire.", ptBR = "aumenta em {1}% a chance de acerto.", ruRU = "повышает вероятность попадания на {1}%.", koKR = "적중률이 {1}%만큼 증가합니다.", zhCN = "使你击中目标的几率提高{1}%。", zhTW = "使你擊中目標的機率提高{1}%。" },
    [3] = { enUS = "Improves your chance to get a critical strike by {1}%.", deDE = "Erhöht Eure kritische Trefferchance um {1}%.", frFR = "augmente vos chances de coup critique de {1}%.", esES = "Mejora un {1}% tu probabilidad de conseguir un golpe crítico.", itIT = "Aumenta del {1}% la probabilità di infliggere un colpo critico.", ptBR = "aumenta em {1}% a chance de acerto crítico.", ruRU = "повышает вероятность критического удара на {1}%.", koKR = "치명타 및 극대화율이 {1}%만큼 증가합니다.", zhCN = "使你造成爆击的几率提高{1}%。", zhTW = "使你造成爆擊的機率提高{1}%。" },
    [4] = { enUS = "Increases damage and healing done by magical spells and effects by up to {1}.", deDE = "Erhöht durch magische Zauber und Effekte verursachten Schaden und Heilung um bis zu {1}.", frFR = "augmente les dégâts et les soins des sorts et effets magiques de {1} au maximum.", esES = "Aumenta hasta {1} p. el daño infligido y la sanación realizada con hechizos y efectos mágicos.", itIT = "Aumenta fino a {1} i danni e la cura di incantesimi ed effetti magici.", ptBR = "aumenta em até {1} o dano causado e a cura realizada por feitiços e efeitos mágicos.", ruRU = "увеличивает урон и силу исцеления магических эффектов и заклинаний максимум на {1} ед.", koKR = "마법 주문 및 효과로 입히는 피해와 치유량이 최대 {1}만큼 증가합니다.", zhCN = "提高法术和魔法效果所造成的伤害和治疗效果，最多{1}点。", zhTW = "提高法術和魔法效果所造成的傷害和治療效果，最多{1}點。" },
    [5] = { enUS = "Reduces chance to be Dodged or Parried by {1}%.", deDE = "Verringert die Chance, dass Gegner Euren Angriffen ausweichen oder sie parieren, um {1}%.", frFR = "réduit les chances que vos attaques soient esquivées ou parées de {1}%.", esES = "Reduce un {1}% la probabilidad de que esquiven o paren tus ataques.", itIT = "Riduce del {1}% la probabilità che i tuoi attacchi vengano schivati o parati.", ptBR = "reduz em {1}% a chance de seus ataques serem esquivados ou aparados.", ruRU = "снижает вероятность, что противник уклонится или парирует ваш удар, на {1}%.", koKR = "공격이 회피되거나 무기 막기에 막힐 확률이 {1}%만큼 감소합니다.", zhCN = "使你的攻击被躲闪或招架的几率降低{1}%。", zhTW = "使你的攻擊被躲閃或招架的機率降低{1}%。" },
    [6] = { enUS = "Restores {1} Mana per {2} sec.", deDE = "Stellt alle {2} Sek. {1} Mana wieder her.", frFR = "Rend {1} points de mana toutes les {2} secondes.", esES = "Restaura {1} p. de maná cada {2} s.", itIT = "Rigenera {1} mana ogni {2} s.", ptBR = "Recupera {1} de mana a cada {2} segundos.", ruRU = "Восполнение {1} ед. маны раз в {2} сек.", koKR = "{2}초당 마나 {1} 회복", zhCN = "每{2}秒回复{1}点法力值。", zhTW = "每{2}秒回覆{1}點法力值。" },
    [7] = { enUS = "Increases damage done to Demons by magical spells and effects by up to {1}.", deDE = "Erhöht den durch magische Zauber und Effekte verursachten Schaden gegen Dämonen um bis zu {1}.", frFR = "augmente les dégâts des sorts et effets magiques contre les démons d’un maximum de {1}.", esES = "Aumenta hasta {1} p. el daño infligido a los demonios con hechizos y efectos mágicos.", itIT = "Aumenta fino a {1} i danni inflitti ai Demoni da incantesimi ed effetti magici.", ptBR = "aumenta em até {1} o dano causado a Demônios por feitiços e efeitos mágicos.", ruRU = "увеличивает урон от заклинаний и магических эффектов против демонов максимум на {1} ед.", koKR = "악마에 대한 주문 및 효과의 공격력이 최대 {1}만큼 증가합니다.", zhCN = "使法术和魔法效果对恶魔造成的伤害提高最多{1}点。", zhTW = "使法術和魔法效果對惡魔造成的傷害提高最多{1}點。" },
    [8] = { enUS = "+{1} Attack Power against Elementals.", deDE = "+{1} Angriffskraft gegen Elementare.", frFR = "+{1} à la puissance d’attaque contre les élémentaires.", esES = "+{1} p. de poder de ataque contra elementales.", itIT = "+{1} potere d'attacco contro gli Elementali.", ptBR = "+{1} de Poder de Ataque contra Elementais.", ruRU = "+{1} к силе атаки против элементалей.", koKR = "정령에 대한 전투력이 {1}만큼 증가합니다.", zhCN = "+{1} 对元素生物攻击强度。", zhTW = "+{1} 對元素生物攻擊強度。" },
    [9] = { enUS = "+{1} Attack Power against Demons.", deDE = "+{1} Angriffskraft gegen Dämonen.", frFR = "+{1} à la puissance d’attaque contre les démons.", esES = "+{1} p. de poder de ataque contra demonios.", itIT = "+{1} potere d'attacco contro i Demoni.", ptBR = "+{1} de Poder de Ataque contra Demônios.", ruRU = "+{1} к силе атаки против демонов.", koKR = "악마에 대한 전투력이 {1}만큼 증가합니다.", zhCN = "+{1} 对恶魔攻击强度。", zhTW = "+{1} 對惡魔攻擊強度。" },
    [10] = { enUS = "Increases your attack speed and casting speed by {1}%.", deDE = "Erhöht Euer Angriffs- und Zaubertempo um {1}%.", frFR = "augmente vos vitesses d’attaque et d’incantation de {1}%.", esES = "Aumenta un {1}% tus velocidades de ataque y de lanzamiento de hechizos.", itIT = "Aumenta del {1}% la velocità d'attacco e di lancio degli incantesimi.", ptBR = "Aumenta sua velocidade de ataque e velocidade de lançamento em {1}%.", ruRU = "повышает скорость атаки и применения заклинаний на {1}%.", koKR = "공격 속도와 시전 속도가 {1}%만큼 증가합니다.", zhCN = "使你的攻击速度和施法速度提高{1}%。", zhTW = "使你的攻擊速度和施法速度提高{1}%。" },
    [11] = { enUS = "Your spells pierce {1} Magical Resistance.", deDE = "Eure Zauber durchdringen {1} Zauberwiderstände.", frFR = "vos sorts pénètrent {1} de la résistance magique.", esES = "Tus hechizos perforan {1} p. de resistencia mágica.", itIT = "I tuoi incantesimi penetrano {1} punti di resistenza magica.", ptBR = "seus feitiços ignoram {1} de Resistência Mágica.", ruRU = "ваши заклинания преодолевают {1} сопротивления магии.", koKR = "주문이 마법 저항력을 {1}만큼 관통합니다.", zhCN = "你的法术可穿透目标的{1}点魔法抗性。", zhTW = "你的法術可穿透目標的{1}點魔法抗性。" },
    [12] = { enUS = "Increases damage done by Holy spells and effects by up to {1}.", deDE = "Erhöht den von Heiligzaubern und -effekten verursachten Schaden um bis zu {1}.", frFR = "augmente les dégâts des sorts et effets magiques du sacré d’un maximum de {1}.", esES = "Aumenta hasta {1} p. el daño infligido con hechizos y efectos Sagrados.", itIT = "Aumenta fino a {1} i danni inflitti da incantesimi ed effetti Sacri.", ptBR = "aumenta em até {1} o dano causado por feitiços e efeitos Sagrados.", ruRU = "увеличивает урон от эффектов и заклинаний светлой магии максимум на {1} ед.", koKR = "신성 주문과 효과에 의한 공격력이 최대 {1}만큼 증가합니다.", zhCN = "使神圣法术和效果所造成的伤害提高最多{1}点。", zhTW = "使神聖法術和效果所造成的傷害提高最多{1}點。" },
    [13] = { enUS = "Wrath critical strikes extend the duration of your Insect Swarm on the target by {1} sec. Against Beasts, this duration is extended by an additional {2} sec.", deDE = "Kritische Treffer mit 'Zorn' verlängern die Dauer von 'Insektenschwarm' auf dem Ziel um {1} Sek. Gegen Wildtiere wird die Dauer um weitere {2} Sek. verlängert.", frFR = "Les coups critiques de Colère prolongent les effets de votre Essaim d’insectes sur la cible de {1} s. Lorsque la cible est une bête, les effets sont prolongés de {2} s de plus.", esES = "Los golpes críticos de Cólera prolongan la duración de tu Enjambre de insectos contra el objetivo en {1} s. Contra bestias, esta duración se prolonga {2} s más.", itIT = "I colpi critici di Ira prolungano di {1} s la durata di Sciame d'Insetti sul bersaglio. Contro le Bestie la durata è prolungata di altri {2} s.", ptBR = "Acertos críticos de Ira prolongam em {1} s a duração da sua Nuvem de Insetos no alvo. Contra feras, a duração é prolongada em mais {2} s.", ruRU = "Критические удары \"Гнева\" продлевают действие эффекта \"Рой насекомых\" на цели на {1} сек. Против зверей время действия продлевается еще на {2} сек.", koKR = "천벌이 치명타 및 극대화 효과를 발휘하면 대상에게 걸린 곤충 떼의 지속시간이 {1}초만큼 연장됩니다. 대상이 야수일 경우 지속시간이 추가로 {2}초만큼 연장됩니다.", zhCN = "愤怒的爆击会使你对目标施加的虫群效果持续时间延长{1}秒。对阵野兽时，该持续时间会额外延长{2}秒。", zhTW = "憤怒的爆擊會使你對目標施加的蟲群效果持續時間延長{1}秒。對陣野獸時，該持續時間會額外延長{2}秒。" },
    [14] = { enUS = "Increases damage done to Dragonkin by magical spells and effects by up to {1}.", deDE = "Erhöht den durch magische Zauber und Effekte verursachten Schaden gegen Drachkin um bis zu {1}.", frFR = "augmente les dégâts des sorts et effets magiques contre les draconiens d’un maximum de {1}.", esES = "Aumenta hasta {1} p. el daño infligido a los dragonantes con hechizos y efectos mágicos.", itIT = "Aumenta fino a {1} i danni inflitti ai Dragoidi da incantesimi ed effetti magici.", ptBR = "aumenta em até {1} o dano causado a Draconianos por feitiços e efeitos mágicos.", ruRU = "увеличивает урон от заклинаний и магических эффектов против драконов максимум на {1} ед.", koKR = "용족에 대한 주문 및 효과의 공격력이 최대 {1}만큼 증가합니다.", zhCN = "使法术和魔法效果对龙类造成的伤害提高最多{1}点。", zhTW = "使法術和魔法效果對龍類造成的傷害提高最多{1}點。" },
    [15] = { enUS = "Restores {1} Health when you kill a Dragonkin that gives experience. This effect cannot occur more than once every {2} sec. ({3}s cooldown)", deDE = "Stellt {1} Gesundheit wieder her, wenn Ihr einen Drachkin tötet, der Erfahrung gewährt. Dieser Effekt kann nur ein Mal alle {2} Sek. auftreten. ({3}s Abklingzeit)", frFR = "Rend {1} points de vie lorsque vous tuez une cible draconienne qui rapporte de l’expérience. Cet effet ne peut pas se produire plus d’une fois toutes les {2} s. ({3}sec de recharge)", esES = "Restaura {1} p. de salud cuando matas a un dragonante que aporta experiencia. Este efecto no puede ocurrir más de una vez cada {2} s. ({3}s de reutilización)", itIT = "Ripristina {1} punti salute quando uccidi un Dragoide che concede esperienza. Questo effetto non può verificarsi più di una volta ogni {2} s. (Tempo di recupero: {3} s)", ptBR = "Recupera {1} pontos de vida após matar um draconiano que conceda experiência. Este efeito só pode ocorrer uma vez a cada {2} s. ({3}s de recarga)", ruRU = "Восполняет {1} ед. здоровья, когда вы убиваете дракона, за победу над которым начисляется опыт. Этот эффект срабатывает не чаще раза в {2} сек. (Восстановление: {3}с)", koKR = "용족을 처치하고 경험치를 얻으면 {1}의 생명력을 회복합니다. 이 효과는 {2}초마다 한 번씩만 발동합니다. ({3}초 재사용 대기시간)", zhCN = "当你杀死一名可获得经验值的龙类时，为你恢复{1}点生命值。该效果每{2}秒最多只能触发一次。（{3}秒 冷却）", zhTW = "當你殺死一名可獲得經驗值的龍類時，為你恢復{1}點生命值。該效果每{2}秒最多隻能觸發一次。（{3}秒 冷卻）" },
    [16] = { enUS = "+{1} Attack Power against Humanoids.", deDE = "+{1} Angriffskraft gegen Humanoide.", frFR = "+{1} à la puissance d’attaque contre les humanoïdes.", esES = "+{1} p. de poder de ataque contra humanoides.", itIT = "+{1} potere d'attacco contro gli Umanoidi.", ptBR = "+{1} de Poder de Ataque contra Humanoides.", ruRU = "+{1} к силе атаки против гуманоидов.", koKR = "인간형에 대한 전투력이 {1}만큼 증가합니다.", zhCN = "+{1} 对人形生物攻击强度。", zhTW = "+{1} 對人形生物攻擊強度。" },
    [17] = { enUS = "Deal {1} to {2} Frost damage and slow movement speed by {3}% for {4} sec. Strikes up to {5} additional nearby enemies, may strike the original target multiple times.", deDE = "Verursacht {1} bis {2} Frostschaden und verringert {4} Sek. lang die Bewegungsgeschwindigkeit um {3}%. Trifft bis zu {5} weitere Gegner in der Nähe und kann das ursprüngliche Ziel mehrfach treffen.", frFR = "Inflige {1} à {2} points de dégâts de givre et réduit la vitesse de déplacement de {3} % pendant {4} sec. Frappe jusqu’à {5} ennemis supplémentaires et peut toucher la cible originale plusieurs fois.", esES = "Inflige {1} al {2} p. de daño de Escarcha y reduce la velocidad de movimiento un {3}% durante {4} s. Golpea hasta a {5} enemigos cercanos extra y puede golpear varias veces al objetivo original.", itIT = "Infligge da {1} a {2} danni da Gelo e riduce la velocità di movimento del {3}% per {4} s. Colpisce fino ad altri {5} nemici vicini e può colpire più volte il bersaglio originale.", ptBR = "Causa {1} para {2} de dano de Gelo e reduz em {3}% a velocidade de movimento por {4} s. Atinge até {5} inimigos próximos adicionais e pode atingir o alvo original várias vezes.", ruRU = "Наносит {1} в {2} ед. урона от магии льда и снижает скорость передвижения на {3}% на {4} сек. Поражает до {5} ближайших противников. Может многократно поразить первую цель.", koKR = "{1} 에서 {2}의 냉기 피해를 입히고 {4}초 동안 이동 속도를 {3}%만큼 감소시킵니다. 추가로 최대 {5}명의 주위 적을 공격하며, 처음 대상을 여러 번 공격할 수도 있습니다.", zhCN = "造成{1}至{2}点冰霜伤害并使移动速度降低{3}%，持续{4}秒。最多可弹射至{5}个附近的额外敌人，可能会多次击中初始目标。", zhTW = "造成{1}至{2}點冰霜傷害並使移動速度降低{3}%，持續{4}秒。最多可彈射至{5}個附近的額外敵人，可能會多次擊中初始目標。" },
    [18] = { enUS = "Shred damage extends the duration of your Rake on the target by {1} sec. Against Demons, this duration is extended by an additional {2} sec.", deDE = "Schaden durch 'Schreddern' verlängert die Dauer Eures 'Krallenhiebs' auf dem Ziel um {1} Sek. Gegen Dämonen wird die Dauer um weitere {2} Sek. verlängert.", frFR = "Les dégâts de Lambeau prolongent les effets de Griffure sur la cible de {1} s. Lorsque la cible est une entité démoniaque, les effets sont prolongés de {2} s de plus.", esES = "El daño de Triturar prolonga la duración de tu Arañazo contra el objetivo en {1} s. Contra demonios, esta duración se prolonga {2} s más.", itIT = "I danni di Lacerazione prolungano di {1} s la durata di Graffio sul bersaglio. Contro i Demoni la durata è prolungata di altri {2} s.", ptBR = "O dano de Despedaçar prolonga em {1} s a duração do seu Estraçalhar no alvo. Contra demônios, a duração é prolongada em mais {2} s.", ruRU = "Урон от способности \"Полоснуть\" продлевает действие эффекта \"Глубокая рана\" на цели на {1} сек. Против демонов время действия продлевается еще на {2} сек.", koKR = "칼날 발톱으로 피해를 입히면 대상에게 걸린 갈퀴 발톱의 지속시간이 {1}초만큼 연장됩니다. 대상이 악마일 경우 지속시간이 추가로 {2}초만큼 연장됩니다.", zhCN = "撕碎造成的伤害会使你对目标施加的扫击效果持续时间延长{1}秒。对阵恶魔时，该持续时间会额外延长{2}秒。", zhTW = "撕碎造成的傷害會使你對目標施加的掃擊效果持續時間延長{1}秒。對陣惡魔時，該持續時間會額外延長{2}秒。" },
    [19] = { enUS = "Increases movement speed while walking backwards by {1}% for {2} sec. ({3} Min Cooldown)", deDE = "Erhöht die Bewegungsgeschwindigkeit bei der Rückwärtsbewegung {2} Sek. lang um {1}%. ({3} Min. Abklingzeit)", frFR = "Augmente la vitesse de déplacement lorsque vous marchez à reculons de {1} % pendant {2} sec. ({3} min de recharge)", esES = "Aumenta la velocidad de movimiento mientras caminas hacia atrás un {1}% durante {2} s. ({3} min de reutilización)", itIT = "Aumenta del {1}% la velocità di movimento quando cammini all'indietro per {2} s. (Recupero: {3} min)", ptBR = "Aumenta em {1}% a velocidade de movimento ao andar para trás por {2} s. ({3} min de recarga)", ruRU = "Повышает скорость передвижения в обратном направлении на {1}% на {2} сек. (Восстановление: {3} мин.)", koKR = "뒤로 걷는 동안 이동 속도가 {2}초 동안 {1}%만큼 증가합니다. (재사용 대기시간 {3}분)", zhCN = "后退时移动速度提高{1}%，持续{2}秒。（{3}分钟冷却）", zhTW = "後退時移動速度提高{1}%，持續{2}秒。（{3}分鐘冷卻）" },
    [20] = { enUS = "Best kept in your back pocket.", deDE = "Am besten in der Gesäßtasche aufbewahren.", frFR = "À garder dans la poche arrière.", esES = "Mejor guardarlo en el bolsillo de atrás.", itIT = "Meglio tenerlo nella tasca posteriore.", ptBR = "Melhor guardar no bolso de trás.", ruRU = "Лучше держать в заднем кармане.", koKR = "뒷주머니에 넣어 두는 게 제일입니다.", zhCN = "最好放在后兜里。", zhTW = "最好放在後兜裡。" },
    [21] = { enUS = "Teaches you how to summon this mount.", deDE = "Lehrt Euch, dieses Reittier herbeizurufen.", frFR = "Vous apprend à invoquer cette monture.", esES = "Te enseña a invocar esta montura.", itIT = "Ti insegna a evocare questa cavalcatura.", ptBR = "Ensina você a invocar esta montaria.", ruRU = "Учит призывать этого скакуна.", koKR = "이 탈것을 소환하는 방법을 배웁니다.", zhCN = "教你召唤这个坐骑。", zhTW = "教你召喚這個坐騎。" },
    [22] = { enUS = "Summons and dismisses a rideable moose.", deDE = "Ruft einen reitbaren Elch herbei oder entlässt ihn.", frFR = "Invoque ou renvoie un élan qui peut être monté.", esES = "Invoca y retira un alce que se puede montar.", itIT = "Evoca e congeda un alce cavalcabile.", ptBR = "Invoca e dispensa um alce montável.", ruRU = "Призывает и отпускает ездового лося.", koKR = "탈것으로 쓸 수 있는 큰사슴을 소환하거나 해제합니다.", zhCN = "召唤或解散一只可骑乘的驼鹿。", zhTW = "召喚或解散一隻可騎乘的駝鹿。" },
    [23] = { enUS = "Strength increased by {1} in Mountainous areas.", deDE = "Stärke in gebirgigen Gebieten um {1} erhöht.", frFR = "Force augmentée de {1} dans les zones montagneuses.", esES = "Fuerza aumentada {1} p. en zonas montañosas.", itIT = "Forza aumentata di {1} nelle zone montuose.", ptBR = "Força aumentada em {1} em áreas montanhosas.", ruRU = "Сила увеличена на {1} в горной местности.", koKR = "산악 지역에서 힘이 {1}만큼 증가합니다.", zhCN = "在山地区域力量提高{1}点。", zhTW = "在山地區域力量提高{1}點。" },
    [0] = { enUS = "Teaches you how to craft {1}.", deDE = "Lehrt Euch, wie man {1} herstellt.", frFR = "Vous apprend à créer : {1}.", esES = "Te enseña a crear: {1}.", itIT = "Insegna a creare: {1}.", ptBR = "Ensina a fazer {1}.", ruRU = "Обучает изготовлению предмета: {1}.", koKR = "{1} 만드는 법을 배웁니다.", zhCN = "教你如何制作{1}。", zhTW = "教你如何製作{1}。" },
}
FDJ.ITEM_PREVIEW_TEXTS = TEXTS


local ITEMS = {
    [269027] = { q = 4, i = "inv_sword_1h_raidbarrowc60_d_01", b = 1, rl = 60, sell = 111878, sl = "INVTYPE_WEAPON", t = "Sword", dmg = { 90, 168, 2.50 }, dps = 51.60, st = { 7, -11 } },
    [278444] = { q = 4, i = "inv_boots_chain_03", b = 1, ar = 315, rl = 60, sell = 54228, sl = "INVTYPE_FEET", t = "Mail", st = { 3, 22, 7, 11, 5, 19 }, fx = { { "E", 2, "1.2" } } },
    [278458] = { q = 4, i = "inv_bracer_16", b = 1, ar = 195, rl = 60, sell = 31068, sl = "INVTYPE_WRIST", t = "Mail", st = { 4, 16, 7, 12, 5, 11 }, fx = { { "E", 4, "9" } } },
    [278459] = { q = 4, i = "inv_boots_plate_06", b = 1, ar = 544, rl = 60, sell = 54475, sl = "INVTYPE_FEET", t = "Plate", st = { 4, 25, 5, 8 }, fx = { { "E", 3, "1.0" }, { "E", 12, "23" } } },
    [278460] = { q = 4, i = "inv_relics_idolofrejuvenation", b = 1, rl = 60, sell = 32166, sl = "INVTYPE_RELIC", t = "Idol", fx = { { "E", 13, "1", "2" } } },
    [278476] = { q = 4, i = "inv_misc_herb_nightmareseed", b = 1, u = 2, rl = 60, sell = 46579, sl = "INVTYPE_TRINKET", res = { 3, 15 }, fx = { { "E", 14, "33" }, { "E", 15, "235", "10", "10" } } },
    [278478] = { q = 4, i = "inv_sword_2h_raidhyjalc60_d_01", b = 1, rl = 60, sell = 133015, sl = "INVTYPE_2HWEAPON", t = "Sword", dmg = { 187, 282, 3.50 }, dps = 67.00, st = { 4, 31, 3, 9, 7, 20 }, fx = { { "E", 16, "60" } } },
    [278495] = { q = 4, i = "inv_jewelry_amulet_02", b = 1, rl = 60, sell = 46398, sl = "INVTYPE_NECK", st = { 5, 6 }, fx = { { "E", 2, "1.1" }, { "E", 4, "27" } } },
    [278608] = { q = 4, i = "inv_chest_leather_05", b = 1, ar = 215, rl = 60, sell = 57998, sl = "INVTYPE_CHEST", t = "Leather", st = { 7, 23, 5, 13, 6, 20 }, fx = { { "E", 3, "1.0" }, { "E", 1, "44", "15" } } },
    [278670] = { q = 4, i = "inv_knife_1h_raidbarrowc60_d_01", b = 1, rl = 60, sell = 108821, sl = "INVTYPE_WEAPON", t = "Dagger", dmg = { 65, 121, 1.80 }, dps = 51.67, st = { 3, 14, 7, 6 }, fx = { { "E", 9, "33" } } },
    [278671] = { q = 4, i = "inv_staff_04", b = 1, rl = 60, sell = 136526, sl = "INVTYPE_2HWEAPON", t = "Staff", dmg = { 127, 192, 3.20 }, dps = 49.84, st = { 7, 27, 5, 25 }, fx = { { "E", 10, "2.0" }, { "E", 4, "98" }, { "E", 6, "4", "5" } } },
    [278685] = { q = 4, i = "inv_bracer_17", b = 1, ar = 370, rl = 60, sell = 47990, sl = "INVTYPE_WRIST", t = "Plate", st = { 4, 23, 7, 10 }, fx = { { "E", 5, "1.1" } } },
    [278913] = { q = 4, i = "inv_misc_organ_01", b = 1, rl = 60, sell = 47461, sl = "INVTYPE_NECK", st = { 7, 12, 5, 10, 6, 11 }, fx = { { "E", 1, "40", "13" } } },
    [278915] = { q = 4, i = "inv_shoulder_27", b = 1, ar = 610, rl = 60, sell = 62629, sl = "INVTYPE_SHOULDER", t = "Plate", st = { 4, 23 }, fx = { { "E", 2, "1.1" }, { "E", 3, "1.5" }, { "E", 23, "6" } } },
    [278916] = { q = 4, i = "inv_belt_28", b = 1, ar = 445, rl = 60, sell = 38301, sl = "INVTYPE_WAIST", t = "Plate", st = { 7, 7, 5, 9 }, fx = { { "E", 3, "2.0" }, { "E", 1, "29", "10" } } },
    [278923] = { q = 4, i = "inv_gauntlets_24", b = 1, ar = 69, rl = 60, sell = 24604, sl = "INVTYPE_HAND", t = "Cloth", st = { 7, 15, 5, 23, 6, -15 }, fx = { { "E", 3, "1.5" }, { "E", 1, "33", "11" } } },
    [278937] = { q = 4, i = "inv_boots_chain_10", b = 1, ar = 307, rl = 60, sell = 49353, sl = "INVTYPE_FEET", t = "Mail", st = { 4, 22, 7, 14, 5, 18 }, fx = { { "E", 8, "33" } } },
    [278940] = { q = 4, i = "inv_helmet_08", b = 1, ar = 87, rl = 60, sell = 33113, sl = "INVTYPE_HEAD", t = "Cloth", st = { 5, 26 }, fx = { { "E", 1, "86", "29" } } },
    [278941] = { q = 4, i = "inv_gauntlets_14", b = 1, ar = 131, rl = 60, sell = 27915, sl = "INVTYPE_HAND", t = "Leather", st = { 7, 12, 5, 12 }, fx = { { "E", 2, "1.9" }, { "E", 10, "1.0" }, { "E", 4, "19" } } },
    [278943] = { q = 4, i = "inv_bracer_05", b = 1, ar = 195, rl = 60, sell = 31087, sl = "INVTYPE_WRIST", t = "Mail", st = { 7, 11, 5, 8 }, fx = { { "E", 4, "15" }, { "E", 11, "5" } } },
    [278945] = { q = 4, i = "inv_jewelry_ring_21", b = 1, u = 2, rl = 60, sell = 41765, sl = "INVTYPE_FINGER", st = { 3, 20, 7, 12 }, fx = { { "E", 5, "0.9" } } },
    [278946] = { q = 4, i = "inv_shoulder_03", b = 1, ar = 83, rl = 60, sell = 34666, sl = "INVTYPE_SHOULDER", t = "Cloth", st = { 7, 11 }, fx = { { "E", 2, "1.5" }, { "E", 3, "1.0" }, { "E", 4, "26" } } },
    [278957] = { q = 4, i = "inv_bow_2h_skybornec60_b_01", b = 1, rl = 60, sell = 81883, sl = "INVTYPE_RANGED", t = "Crossbow", dmg = { 99, 150, 3.10 }, dps = 40.16, st = { 3, 8 }, fx = { { "C", 17, "48", "60", "40", "5", "2" } } },
    [278964] = { q = 4, i = "inv_chest_cloth_17", b = 1, ar = 107, rl = 60, sell = 41601, sl = "INVTYPE_CHEST", t = "Cloth", st = { 7, 19 }, fx = { { "E", 4, "30" }, { "E", 11, "6" }, { "E", 7, "35" } } },
    [278967] = { q = 4, i = "inv_pants_mail_08", b = 1, ar = 390, rl = 60, sell = 63115, sl = "INVTYPE_LEGS", t = "Mail", st = { 7, 16, 5, 27, 6, 12 }, fx = { { "E", 3, "1.0" }, { "E", 1, "44", "15" } } },
    [278969] = { q = 4, i = "inv_relics_idolofferocity", b = 1, rl = 60, sell = 31797, sl = "INVTYPE_RELIC", t = "Idol", fx = { { "E", 18, "1", "2" } } },
    [278975] = { q = 4, i = "inv_misc_pocketwatch_02", b = 1, u = 2, rl = 60, sell = 44492, sl = "INVTYPE_TRINKET", fx = { { "E", 10, "1.5" }, { "U", 19, "200", "12", "5" } }, fl = 20 },
    [278977] = { q = 4, i = "inv_bracer_leather_raiddruidhyjalc60_d_01", b = 1, ar = 94, rl = 60, sell = 31125, sl = "INVTYPE_WRIST", t = "Leather", st = { 3, 19, 7, 10 }, fx = { { "E", 2, "1.5" } } },
    [278988] = { q = 4, i = "inv_glove_leather_skybornec60_b_01", b = 1, ar = 286, rl = 60, sell = 34920, sl = "INVTYPE_HAND", t = "Mail", st = { 7, 12 }, fx = { { "E", 2, "1.2" }, { "E", 3, "1.0" }, { "E", 4, "23" }, { "E", 11, "4" } } },
    [278989] = { q = 4, i = "inv_belt_39", b = 1, ar = 458, rl = 60, sell = 41124, sl = "INVTYPE_WAIST", t = "Plate", st = { 4, 27, 7, 8, 5, 8 }, fx = { { "E", 3, "0.5" }, { "E", 4, "13" } } },
    [279034] = { q = 4, i = "inv_gauntlets_27", b = 1, rl = 60, cl = { "HUNTER", "MAGE", "DRUID" } },
    [279035] = { q = 4, i = "inv_gauntlets_27", b = 1, rl = 60, cl = { "PALADIN", "ROGUE", "PRIEST" } },
    [279036] = { q = 4, i = "inv_gauntlets_27", b = 1, rl = 60, cl = { "WARRIOR", "SHAMAN", "WARLOCK" } },
    [279037] = { q = 4, i = "inv_pants_plate_17", b = 1, rl = 60, cl = { "HUNTER", "MAGE", "DRUID" } },
    [279038] = { q = 4, i = "inv_pants_plate_17", b = 1, rl = 60, cl = { "PALADIN", "ROGUE", "PRIEST" } },
    [279039] = { q = 4, i = "inv_pants_plate_17", b = 1, rl = 60, cl = { "WARRIOR", "SHAMAN", "WARLOCK" } },
    [280205] = { q = 4, i = "inv_misc_cape_03", b = 1, ar = 55, rl = 60, sell = 34134, sl = "INVTYPE_CLOAK", st = { 7, 11, 5, 11, 6, 6 }, fx = { { "E", 10, "1.0" }, { "E", 1, "33", "11" } } },
    [280208] = { q = 4, i = "inv_bracer_cloth_raidmagehyjalc60_d_01", b = 1, ar = 48, rl = 60, sell = 23020, sl = "INVTYPE_WRIST", t = "Cloth", st = { 7, 13, 5, 12 }, fx = { { "E", 4, "18" }, { "E", 11, "3" } } },
    [280210] = { q = 4, i = "inv_chest_leather_08", b = 1, ar = 458, rl = 60, sell = 69584, sl = "INVTYPE_CHEST", t = "Mail", st = { 4, 21, 7, 21, 5, 15 }, fx = { { "E", 2, "1.0" }, { "E", 4, "23" } } },
    [280603] = { q = 4, i = 7949972, b = 3, rl = 60, mt = 2, rsp = { 33391, "Journeyman Riding" }, fx = { { "U", 21 }, { "D", 22 } } },
}
FDJ.ITEM_PREVIEW = ITEMS




do
    local GUN = { deDE = "Schusswaffe", frFR = "Arme à feu", esES = "Arma de fuego", itIT = "Arma da fuoco", ptBR = "Arma de Fogo",
        ruRU = "Огнестрельное", koKR = "총", zhCN = "枪械", zhTW = "槍械" }
    for lang, word in pairs(GUN) do
        local content = FDJ.ContentLocales and FDJ.ContentLocales[lang]
        if content then
            content.slotParts = content.slotParts or {}
            if content.slotParts.Gun == nil then content.slotParts.Gun = word end
        end
    end
end

local function Lang()
    return (FDJ.GetLanguage and FDJ.GetLanguage()) or "enUS"
end


local function Text(id, ...)
    local row = TEXTS[id]
    if not row then return "" end
    local s = row[Lang()] or row.enUS
    local args = { ... }
    return (s:gsub("{(%d+)}", function(n) return tostring(args[tonumber(n)] or "") end))
end



local function G(name, fallback)
    local v = _G[name]
    if type(v) == "string" and v ~= "" then return v end
    return fallback
end

local function Specs(fmt)
    local n = 0
    for _ in tostring(fmt):gmatch("%%[%d%.%-%$]*[cdsfi]") do n = n + 1 end
    return n
end



local function GF(name, fallback, ...)
    local fmt = G(name, fallback)
    if Specs(fmt) ~= Specs(fallback) then fmt = fallback end
    local ok, s = pcall(string.format, fmt, ...)
    if ok and s then return s end
    local ok2, s2 = pcall(string.format, fallback, ...)
    return ok2 and s2 or ""
end

local function Word(english)
    if FDJ.LocalizeItemSlot then return FDJ.LocalizeItemSlot(english) or english end
    return english
end

local function ItemName(id, english)
    local name
    if C_Item and C_Item.GetItemInfo then name = C_Item.GetItemInfo(id) end
    if not name and GetItemInfo then name = GetItemInfo(id) end
    return name or english
end

local WHITE, RED = { 1, 1, 1 }, { 1, 0.13, 0.13 }
local GREEN = { 0.12, 1.00, 0.00 }
local GOLD = { 1.00, 0.82, 0.00 }

local STATS = {
    [3] = { "ITEM_MOD_AGILITY", "%c%s Agility" },
    [4] = { "ITEM_MOD_STRENGTH", "%c%s Strength" },
    [5] = { "ITEM_MOD_INTELLECT", "%c%s Intellect" },
    [6] = { "ITEM_MOD_SPIRIT", "%c%s Spirit" },
    [7] = { "ITEM_MOD_STAMINA", "%c%s Stamina" },
}

local SLOTNAME = { INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulder", INVTYPE_CLOAK = "Back", INVTYPE_CHEST = "Chest",
    INVTYPE_WRIST = "Wrist", INVTYPE_HAND = "Hands", INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet", INVTYPE_FINGER = "Finger",
    INVTYPE_TRINKET = "Trinket", INVTYPE_WEAPON = "One-Hand", INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_HOLDABLE = "Held In Off-hand", INVTYPE_RANGED = "Ranged", INVTYPE_THROWN = "Thrown", INVTYPE_RELIC = "Relic" }
local SCHOOLS = { "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane" }
local STANDING = { Hated = 1, Hostile = 2, Unfriendly = 3, Neutral = 4, Friendly = 5, Honored = 6, Revered = 7, Exalted = 8 }
local TRIGGER = {
    E = { "ITEM_SPELL_TRIGGER_ONEQUIP", "Equip:" },
    U = { "ITEM_SPELL_TRIGGER_ONUSE", "Use:" },
    C = { "ITEM_SPELL_TRIGGER_ONPROC", "Chance on hit:" },
}

local function Add(tip, text, c, wrap)
    c = c or WHITE
    tip:AddLine(text, c[1], c[2], c[3], wrap and true or nil)
end

local function PlayerClass()
    if UnitClass then return select(2, UnitClass("player")) end
end


local function Body(tip, it, made)
    if it.b == 1 then Add(tip, G("ITEM_BIND_ON_PICKUP", "Binds when picked up"))
    elseif it.b == 2 then Add(tip, G("ITEM_BIND_ON_EQUIP", "Binds when equipped"))
    elseif it.b == 3 then Add(tip, G("ITEM_BIND_ON_USE", "Binds when used")) end
    if it.uc then Add(tip, GF("ITEM_LIMIT_CATEGORY_MULTIPLE", "Unique-Equipped: %s (%d)", it.uc[1], it.uc[2]))
    elseif it.u == 2 then Add(tip, G("ITEM_UNIQUE_EQUIPPABLE", "Unique-Equipped"))
    elseif it.u == 1 then Add(tip, G("ITEM_UNIQUE", "Unique")) end
    if it.quest then Add(tip, G("ITEM_STARTS_QUEST", "This Item Begins a Quest")) end


    if it.mt then
        Add(tip, G("MOUNT", "Mount") .. (it.mt == 2 and (" |cff9d9d9d" .. Text(-2) .. "|r") or ""))
    end
    if it.sl then
        local slot = G(it.sl, SLOTNAME[it.sl] or it.sl)
        if it.t then
            tip:AddDoubleLine(slot, Word(it.t), 1, 1, 1, 1, 1, 1)
        else
            Add(tip, slot)
        end
    end
    if it.dmg then
        local lo, hi = tostring(it.dmg[1]), tostring(it.dmg[2])
        local dmg
        if it.dmgs then
            local school = G("STRING_SCHOOL_" .. string.upper(it.dmgs), it.dmgs)
            dmg = GF("DAMAGE_TEMPLATE_WITH_SCHOOL", "%s - %s %s Damage", lo, hi, school)
        else
            dmg = GF("DAMAGE_TEMPLATE", "%s - %s Damage", lo, hi)
        end
        tip:AddDoubleLine(dmg, G("SPEED", "Speed") .. " " .. string.format("%.2f", it.dmg[3]), 1, 1, 1, 1, 1, 1)
        if it.dps then Add(tip, GF("DPS_TEMPLATE", "(%s damage per second)", string.format("%.1f", it.dps))) end
    end
    if it.ar then Add(tip, GF("ARMOR_TEMPLATE", "%s Armor", tostring(it.ar))) end
    if it.bl then Add(tip, GF("SHIELD_BLOCK_TEMPLATE", "%d Block", it.bl)) end
    local st = it.st or {}
    for i = 1, #st, 2 do
        local id, v = st[i], st[i + 1]
        if id == 50 then
            Add(tip, GF("ARMOR_TEMPLATE", "%s Armor", (v < 0 and "-" or "+") .. math.abs(v)))
        elseif STATS[id] then
            local fmt = G(STATS[id][1], STATS[id][2])
            if not fmt:find("%%c") then fmt = STATS[id][2] end
            local ok, s = pcall(string.format, fmt, v < 0 and 45 or 43, math.abs(v))
            if not ok then s = string.format(STATS[id][2], v < 0 and 45 or 43, math.abs(v)) end
            Add(tip, s)
        end
    end
    local res = it.res or {}
    for i = 1, #res, 2 do
        local school, v = res[i], res[i + 1]
        Add(tip, "+" .. v .. " " .. G("RESISTANCE" .. school .. "_NAME", (SCHOOLS[school] or "") .. " Resistance"))
    end
    if it.du then Add(tip, GF("DURABILITY_TEMPLATE", "Durability %d / %d", it.du, it.du)) end
    if it.cl then
        local names, mine = {}, PlayerClass()
        local ok = false
        for _, token in ipairs(it.cl) do
            names[#names + 1] = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token]) or (token:sub(1, 1) .. token:sub(2):lower())
            if token == mine then ok = true end
        end
        Add(tip, GF("ITEM_CLASSES_ALLOWED", "Classes: %s", table.concat(names, ", ")), (ok or not mine) and WHITE or RED)
    end
    if it.rl then
        local low = UnitLevel and (UnitLevel("player") or 0) < it.rl
        Add(tip, GF("ITEM_MIN_LEVEL", "Requires Level %d", it.rl), low and RED or WHITE)
    end
    if it.rep then
        local faction
        if C_Reputation and C_Reputation.GetFactionDataByID then
            local okF, data = pcall(C_Reputation.GetFactionDataByID, it.rep[1])
            faction = okF and type(data) == "table" and data.name or nil
        end
        if not faction and GetFactionInfoByID then
            local okF, n = pcall(GetFactionInfoByID, it.rep[1])
            faction = okF and n or nil
        end
        local standing = G("FACTION_STANDING_LABEL" .. (STANDING[it.rep[3]] or 4), it.rep[3])
        Add(tip, GF("ITEM_REQ_REPUTATION", "Requires %s - %s", faction or it.rep[2], standing))
    end
    if it.note then Add(tip, Text(it.note), WHITE, true) end
    if it.sk then Add(tip, GF("ITEM_MIN_SKILL", "Requires %s (%d)", Word(it.sk[1]), it.sk[2])) end
    if it.rsp then
        local n
        if C_Spell and C_Spell.GetSpellName then
            local okS, s = pcall(C_Spell.GetSpellName, it.rsp[1])
            if okS and type(s) == "string" and s ~= "" then n = s end
        end
        if not n and GetSpellInfo then
            local okS, s = pcall(GetSpellInfo, it.rsp[1])
            if okS and type(s) == "string" and s ~= "" then n = s end
        end
        Add(tip, GF("ITEM_REQ_SKILL", "Requires %s", n or it.rsp[2]))
    end
    local green = GREEN
    if type(GREEN_FONT_COLOR) == "table" and type(GREEN_FONT_COLOR.r) == "number" then
        green = { GREEN_FONT_COLOR.r, GREEN_FONT_COLOR.g, GREEN_FONT_COLOR.b }
    end
    for _, e in ipairs(it.fx or {}) do
        if e[1] == "D" then
            Add(tip, " ")
            Add(tip, Text(e[2]), green, true)
        else
        local tr = TRIGGER[e[1]] or TRIGGER.E
        local body
        if e[2] == 0 then
            body = Text(0, it.mk and ItemName(it.mk.id, e[3]) or e[3])
        else
            body = Text(e[2], e[3], e[4], e[5], e[6], e[7])
        end
        local trigger = G(tr[1], tr[2])
        Add(tip, trigger .. (trigger:find("：$") and "" or " ") .. body, green, true)
        end
    end
    if it.fl then Add(tip, "\"" .. Text(it.fl) .. "\"", GOLD, true) end
    if it.mk then
        tip:AddLine(" ")
        local rgb = FDJ.QUALITY_RGB and FDJ.QUALITY_RGB[it.mk.q] or WHITE
        tip:AddLine(ItemName(it.mk.id, it.mk.n), rgb[1], rgb[2], rgb[3])
        Body(tip, it.mk, true)
    end
    if it.rg then
        local parts = {}
        for _, r in ipairs(it.rg) do
            local n = ItemName(r[1], r[2])
            parts[#parts + 1] = r[3] > 1 and (n .. " (" .. r[3] .. ")") or n
        end
        Add(tip, " ")
        Add(tip, Text(-1, table.concat(parts, ", ")), WHITE, true)
    end
    if it.sell and it.sell > 0 and GetCoinTextureString and not made then
        local ok, money = pcall(GetCoinTextureString, it.sell)
        if ok and type(money) == "string" and money ~= "" then
            Add(tip, G("SELL_PRICE", "Sell Price") .. ": " .. money)
        end
    end
end


TEXTS[-2] = { enUS = "(Account-wide)", deDE = "(Accountweit)", frFR = "(Tout le compte)", esES = "(Toda la cuenta)", itIT = "(Tutto l'account)",
    ptBR = "(Toda a conta)", ruRU = "(Для всей учетной записи)", koKR = "(계정 공유)", zhCN = "(账号通用)", zhTW = "(帳號通用)" }


TEXTS[-1] = { enUS = "Requires {1}", deDE = "Benötigt {1}", frFR = "Nécessite {1}", esES = "Requiere {1}", itIT = "Richiede {1}",
    ptBR = "Requer {1}", ruRU = "Требуется: {1}", koKR = "필요: {1}", zhCN = "需要{1}", zhTW = "需要{1}" }


function FDJ.HasItemPreview(id)
    return ITEMS[tonumber(id) or 0] ~= nil
end




function FDJ.ItemPreviewIcon(id)
    local it = ITEMS[tonumber(id) or 0]
    if not it or not it.i then return nil end
    if type(it.i) == "number" then return it.i end
    local path = "Interface\\Icons\\" .. it.i
    if GetFileIDFromPath then
        local ok, fileID = pcall(GetFileIDFromPath, path)
        if ok and fileID then return fileID end
        return nil
    end
    return path
end



function FDJ.ShowItemPreview(tip, id, name)
    local it = ITEMS[tonumber(id) or 0]
    if not it or not tip then return false end
    local rgb = FDJ.QUALITY_RGB and FDJ.QUALITY_RGB[it.q] or WHITE
    tip:AddLine(name or "?", rgb[1], rgb[2], rgb[3])
    Body(tip, it)

    tip:AddLine((FDJ.L and FDJ.L("ITEM_PREVIEW_NOTE")) or "Preview", 1.00, 0.82, 0.00, true)
    return true
end








local function Prune()
    if not (C_Item and C_Item.GetItemInfoInstant) then return end
    local known, unknown = {}, {}
    for id in pairs(ITEMS) do
        local ok, found = pcall(C_Item.GetItemInfoInstant, id)
        if ok and found then known[#known + 1] = id else unknown[#unknown + 1] = id end
    end
    for _, id in ipairs(known) do ITEMS[id] = nil end
    if FDJ.DevPreviewKnown then pcall(FDJ.DevPreviewKnown, known, unknown) end
end

local pruner = CreateFrame("Frame")
pruner:RegisterEvent("PLAYER_ENTERING_WORLD")
pruner:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    Prune()
    if C_Timer and C_Timer.After then C_Timer.After(15, Prune) end
end)
