"
I am the root of the Agent Workbench and its programmatic API: I create, list, stop and delete work sessions, each with its own GT image and agent, under one root folder. My API answers operations, never remote results, and every mutating call goes through the work session's operation queue, so that the UI, scripts and MCP tools act the same way. I hold the layout, the profiles, the catalog of work sessions, the environment (the seams to the outside world), the port allocator, the settings and the monitor. Scripts get the image's own workbench from GtLWorkbenchActivation workbench, which says why when there is none, and copy their scripts from GtLWorkbenchScriptingExamples; examples build their own workbench (root:environment:).
"
Class {
	#name : 'GtLWorkbench',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'profiles',
		'catalog',
		'environment',
		'portAllocator',
		'settings',
		'monitor',
		'announcer',
		'palette',
		'lease',
		'spawnMutex',
		'capacity',
		'registry',
		'managerService',
		'checkpoints',
		'builtInProfiles',
		'lepiterDatabase',
		'newSessionDraft',
		'newSessionFormExtent',
		'terminalApplication',
		'exampleFormChoiceClasses',
		'formatMigrationBackupDirectory',
		'foldsInMemory',
		'categoriesMutex',
		'continuableConversations',
		'journal'
	],
	#classVars : [
		'Default'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private' }
GtLWorkbench class >> default [
	"The internal maker of the image's own workbench (newDefault): the enablement makes it once the workbench is enabled (GtLWorkbenchEnablement>>#defaultWorkbench), so it is never activated from here. Scripts take GtLWorkbenchActivation workbench, which says why when the workbench is not enabled."

	^ Default ifNil: [ Default := self newDefault ]
]

{ #category : 'testing' }
GtLWorkbench class >> defaultIfMade [
	^ Default
]

{ #category : 'instance creation' }
GtLWorkbench class >> layout: aLayout environment: anEnvironment [
	^ self new setLayout: aLayout environment: anEnvironment
]

{ #category : 'menu' }
GtLWorkbench class >> menuGroupNamed: aSymbol [
	"The groups of the workbench's Actions menu in their order: the sessions, the code, the manager agent, inspection and removal."

	| anIndex |
	anIndex := #(#Sessions #Code #'Manager agent' #Inspection #Removal)
			indexOf: aSymbol.
	^ BrMenuItemGroupConfiguration new
		name: aSymbol;
		priority: anIndex * 10
]

{ #category : 'private' }
GtLWorkbench class >> newDefault [
	"A new workbench on the layout the image's enablement decides (GtLWorkbenchRootChoice>>#layout), as the image's own workbench is made."

	^ self
		layout: GtLWorkbenchActivation enablement workbenchLayout
		environment: GtLWorkbenchEnvironment new
]

{ #category : 'accessing' }
GtLWorkbench class >> notMeasuredText [
	"What the Resources view shows for a work session the monitor did not measure yet."

	^ '–'
]

{ #category : 'instance creation' }
GtLWorkbench class >> root: aDirectory environment: anEnvironment [
	^ self layout: (GtLWorkbenchLayout root: aDirectory) environment: anEnvironment
]

{ #category : 'private' }
GtLWorkbench class >> useAsDefault: aWorkbench [
	"Only the enablement, when the image's workbench moves to another root or a failed switch forgets the one it made (GtLWorkbenchEnablement>>#replaceWorkbenchBy:, #forgetTheWorkbench)."

	Default := aWorkbench
]

{ #category : 'actions' }
GtLWorkbench >> activate [
	"The entry points (home card, manager tools, manager service, image startup) activate the workbench through GtLWorkbenchActivation>>activatedWorkbench: the lease, the trash sweep, a descriptor scan, the sweep of agent environment files left by ended runs, then the monitor, which probes and reconnects in the background (never in a UI or MCP request process), and the manager service of the settings. One manager per root: while another live manager holds the lease, or while I am deactivated, nothing is activated and the reason is in the monitor's errors, which the workbench tool shows. Answers self; again is harmless."

	monitor isRunning ifTrue: [ ^ self ].
	self lease acquire ifFalse: [ ^ self noteActivationRefused ].
	self sweepTrash do: [ :each | monitor noteError: each ].
	catalog scan.
	self sweepAgentEnvironmentFiles do: [ :each | monitor noteError: each ].
	monitor start.
	(self mayWrite and: [ settings managerMcpPort notNil ])
		ifTrue: [ [ self managerService restore ]
				on: Error
				do: [ :anError | 
					monitor
						noteError: 'manager service not restored: ' , anError messageText asString ] ].
	self announcer announce: (GtLWorkbenchActivated workbench: self)
]

{ #category : 'accessing' }
GtLWorkbench >> activityNumberAt: aKey of: aWorkSession [
	"A number of the current conversation's activity snapshot, which the descriptor keeps across manager restarts; nil before there is one."

	^ (self activitySnapshotOf: aWorkSession)
		ifNotNil: [ :aSnapshot | aSnapshot at: aKey ifAbsent: [ nil ] ]
]

{ #category : 'private' }
GtLWorkbench >> activitySnapshotOf: aWorkSession [
	^ aWorkSession currentConversation
		ifNotNil: [ :aConversation | aConversation activitySnapshot ]
]

{ #category : 'categories' }
GtLWorkbench >> addCategory: aName [
	^ self changeCategories: [ :theCategories | theCategories add: aName ]
]

{ #category : 'code transfer' }
GtLWorkbench >> addCheckpointNamed: aName [
	"The head of the manager image's Epicea log now: the changes after it are those made from now on."

	^ self checkpoints
		add: (GtLCheckpoint
				named: aName
				at: environment now
				reference: environment epicea headReference)
]

{ #category : 'manager' }
GtLWorkbench >> addManagerToolsTo: aMcpServer [
	"Uses only tools and addTools:, which release v1.1.721 has too; it lacks GtLMcpServer>>addToolsUnlessServed:. Adding again adds no duplicates."

	| theServedNames |
	theServedNames := (aMcpServer tools collect: [ :each | each name ]) asSet.
	aMcpServer
		addTools: ((GtLWorkbenchTool allFor: self)
				reject: [ :each | theServedNames includes: each name ]) asArray
]

{ #category : 'profiles' }
GtLWorkbench >> addProfile: aProfile [
	profiles addFirst: aProfile.
	^ aProfile
]

{ #category : 'admitting' }
GtLWorkbench >> admissionRefusalReasonFor: anOperation [
	"Read at every admission, from the lease file itself. While I am being deactivated, only shutdowns are admitted: those of the quit policy."

	(self lease isBeingWithdrawn and: [ anOperation kindKey ~= #shutdown ])
		ifTrue: [ ^ self deactivatingReason ].
	^ self lease refusalReasonAtAdmission
]

{ #category : 'agent environment' }
GtLWorkbench >> agentEnvironmentEntriesFor: aSpec [
	"Every variable an agent of aSpec gets or is denied, with where it comes from. The session's own names come first; the agent kind adds its setup's names, the MCP servers the names their entries refer to as ${NAME}; inherited values are the manager's; the agent kind's settings entries follow, and the names it removes are dropped last: the session's own names may inherit the Bedrock names. The env keys of the agent folder's Claude settings follow, as Claude Code reads them there, not passed. HOME is never the manager image's: unless the session sets it literally, it is the agent home."

	| anEnvironment theOrigins anAgentKind theInherited theEntries |
	aSpec agentEnvironment ifNil: [ ^ #() ].
	anEnvironment := aSpec agentEnvironment specCopy.
	theOrigins := Dictionary new.
	anEnvironment variables
		keysDo: [ :each | theOrigins at: each put: 'work session' ].
	anAgentKind := aSpec agentKind.
	anAgentKind
		ifNotNil: [ | theBefore |
			theBefore := anEnvironment variables copy.
			anAgentKind addVariablesTo: anEnvironment.
			anEnvironment variables
				keysAndValuesDo: [ :aName :aSource | 
					(theBefore at: aName ifAbsent: [ nil ]) == aSource
						ifFalse: [ theOrigins at: aName put: anAgentKind variablesOriginLabel ] ] ].
	(GtLMcpServerConfiguration enabledFor: aSpec)
		do: [ :aServer | 
			aServer referencedVariableNames
				do: [ :aName | 
					(anEnvironment variables includesKey: aName)
						ifFalse: [ anEnvironment inherit: aName.
							theOrigins at: aName put: 'MCP server ' , aServer name ] ] ].
	theInherited := environment inheritedEnvironment.
	theEntries := OrderedDictionary new.
	anEnvironment variables
		keysAndValuesDo: [ :aName :aSource | 
			theEntries
				at: aName
				put: ((aSource at: 'source') = 'literal'
						ifTrue: [ GtLAgentEnvironmentEntry
								name: aName
								literal: (aSource at: 'value')
								from: (theOrigins at: aName) ]
						ifFalse: [ GtLAgentEnvironmentEntry
								name: aName
								inherited: (theInherited at: aName ifAbsent: [ nil ])
								from: (theOrigins at: aName) ]) ].
	anAgentKind
		ifNotNil: [ anAgentKind environmentEntries
				do: [ :each | 
					theEntries
						at: each key
						put: (GtLAgentEnvironmentEntry
								name: each key
								literal: each value
								from: anAgentKind entriesOriginLabel) ].
			anAgentKind removedVariableNames
				do: [ :each | 
					theEntries
						at: each
						put: (GtLAgentEnvironmentEntry removed: each from: anAgentKind variablesOriginLabel) ] ].
	anAgentKind
		ifNotNil: [ (anAgentKind settingsFileEntriesFor: aSpec)
				do: [ :each | 
					(each keys size = 2
						and: [ each keys first = 'env' and: [ (theEntries includesKey: each keys last) not ] ])
						ifTrue: [ theEntries
								at: each keys last
								put: (GtLAgentEnvironmentEntry name: each keys last inSettings: each) ] ] ].
	anEnvironment setsHomeLiterally
		ifFalse: [ theEntries
				at: 'HOME'
				put: (GtLAgentEnvironmentEntry
						name: 'HOME'
						literal: self agentHome fullName
						from: 'agent home') ].
	^ theEntries values
]

{ #category : 'formats' }
GtLWorkbench >> agentFolderAt: aPath [
	"The agent folder of a work session of mine: its manifest of an older format is backed up where my other files are, or with the folder's configuration backups when it is outside my root."

	| aFolder |
	aFolder := GtLAgentFolder directory: (layout fileAt: aPath).
	^ aFolder
		manifestBackupFile: (self
				formatMigrationBackupOf: aFolder manifestFile
				outside: aFolder backupsDirectory);
		yourself
]

{ #category : 'accessing' }
GtLWorkbench >> agentHome [
	"The HOME of the agents this workbench starts: the agentHome setting, else the account's home."

	^ settings agentHome
		ifNil: [ environment agentHome ]
		ifNotNil: [ :aPath | layout root fileSystem referenceTo: aPath ]
]

{ #category : 'agent' }
GtLWorkbench >> agentHomeFor: aSpec [
	"The HOME the agent of aSpec runs with: the agent home, or the one its profile sets. A typed ~ is this folder."

	^ self agentHomeIn: (self resolvedAgentEnvironmentFor: aSpec)
]

{ #category : 'agent' }
GtLWorkbench >> agentHomeIn: aResolvedEnvironment [
	"The HOME an agent with aResolvedEnvironment gets: the one it sets, else the account's."

	^ (aResolvedEnvironment at: 'HOME' ifAbsent: [ nil ])
		ifNil: [ environment agentHome ]
		ifNotNil: [ :aPath | layout fileAt: aPath ]
]

{ #category : 'announcing' }
GtLWorkbench >> announceCategoriesChanged [
	self announcer
		announce: (GtLWorkbenchCategoriesChanged new
				workbench: self;
				yourself)
]

{ #category : 'announcing' }
GtLWorkbench >> announceSessionsChanged [
	self announcer
		announce: (GtLWorkbenchSessionsChanged new
				workbench: self;
				yourself)
]

{ #category : 'accessing' }
GtLWorkbench >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'claude' }
GtLWorkbench >> awsConfiguration [
	"The AWS configuration of the agent home, where Bedrock values come from when the workbench sets none."

	^ GtLAwsConfiguration in: self agentHome
]

{ #category : 'claude' }
GtLWorkbench >> bedrockSetup [
	"The Bedrock setup a new work session starts from: the workbench's Bedrock settings, then what the agent home's AWS configuration leaves (GtLBedrockClaudeSetup>>completeIn:)."

	^ GtLBedrockClaudeSetup new
		completeIn: self;
		yourself
]

{ #category : 'activation' }
GtLWorkbench >> beginDeactivation [
	self lease beginWithdrawal
]

{ #category : 'profiles' }
GtLWorkbench >> builtInProfiles [
	"Made again only when the <gtLWorkbenchProfile: n> methods changed, so that a profile stays the same object while a form or a request holds it."

	| theSelectors |
	theSelectors := GtLWorkbenchProfile builtInSelectors.
	(builtInProfiles notNil and: [ builtInProfiles key = theSelectors ])
		ifFalse: [ builtInProfiles := theSelectors
					-> (theSelectors collect: [ :each | GtLWorkbenchProfile perform: each ]) ].
	^ builtInProfiles value
]

{ #category : 'accessing' }
GtLWorkbench >> capacity [
	^ capacity
]

{ #category : 'admitting' }
GtLWorkbench >> capacityRefusalFor: anOperation [
	(registry startsImage: anOperation kindKey) ifFalse: [ ^ nil ].
	^ capacity admit: anOperation
]

{ #category : 'accessing' }
GtLWorkbench >> catalog [
	^ catalog
]

{ #category : 'categories' }
GtLWorkbench >> categories [
	"Read at each use: the file is the truth, and only the lease holder writes it. While this manager may not write it, the folds shown are the ones it keeps in memory; once it may write, they are forgotten and the file's are shown."

	| theCategories |
	theCategories := GtLSessionCategories onFile: self layout categoriesFile.
	(self refusalToChange: theCategories)
		ifNil: [ foldsInMemory := nil ]
		ifNotNil: [ :aReason | theCategories foldsInMemory: foldsInMemory ].
	^ theCategories
]

{ #category : 'categories' }
GtLWorkbench >> categoriesMutex [
	"Made on first use by a workbench built before the mutex existed (code loaded into a running manager)."

	^ categoriesMutex ifNil: [ categoriesMutex := Mutex new ]
]

{ #category : 'settings' }
GtLWorkbench >> change: aSetting to: aString [
	"Answers the reason when the change is refused; only the lease holder writes settings.json. The Settings view updates on a change: a setup type offered or no longer offered brings or hides its settings."

	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	(aSetting set: aString in: settings) ifNotNil: [ :aReason | ^ aReason ].
	^ self saveSettings
		ifNil: [ self announcer announce: GtLWorkbenchSettingsChanged new.
			nil ]
]

{ #category : 'categories' }
GtLWorkbench >> changeCategories: aBlock [
	"Answers why the change is refused, or nil when it is written. A change reads the file, changes it and writes it, one at a time: Delete changes the categories from a background process while the user may change them in the UI."

	| aReason |
	aReason := self categoriesMutex
			critical: [ | theCategories |
				theCategories := self categories.
				(self refusalToChange: theCategories)
					ifNil: [ aBlock value: theCategories.
						nil ] ].
	aReason ifNil: [ self announceCategoriesChanged ].
	^ aReason
]

{ #category : 'settings' }
GtLWorkbench >> changeSettingAt: aSettingKey to: aString [
	"The setting of that key, as the Settings view changes it. Answers the reason when refused."

	^ (GtLWorkbenchSettings named: aSettingKey ifNone: [ nil ])
		ifNil: [ 'no setting named ' , aSettingKey printString ]
		ifNotNil: [ :aSetting | self change: aSetting to: aString ]
]

{ #category : 'code transfer' }
GtLWorkbench >> checkpoints [
	^ (checkpoints
		ifNil: [ checkpoints := GtLCheckpoints on: layout checkpointsFile ])
		epicea: environment epicea;
		yourself
]

{ #category : 'conversations' }
GtLWorkbench >> continuableConversationsAt: aKey ifAbsentPut: aBlock [
	"The lists of conversations an agent kind can continue, one per store (a Claude folder), kept so a store is read once until its Refresh."

	^ (continuableConversations
		ifNil: [ continuableConversations := Dictionary new ])
		at: aKey
		ifAbsentPut: aBlock
]

{ #category : 'accessing' }
GtLWorkbench >> countsText [
	^ 'Sessions (' , self workSessions size printString , ')'
		, (self stateCountsText ifNotEmpty: [ :aText | ' · ' , aText ])
]

{ #category : 'api' }
GtLWorkbench >> create: aRequest [
	^ self create: aRequest previewed: aRequest preview
]

{ #category : 'api' }
GtLWorkbench >> create: aRequest previewed: aCreateOperation [
	"Submits the operation whose steps were shown (its builder already ran), asked by whoever submits it now. An operation submitted before is refused by a record of its own and stays as it is."

	| aQueue theProblems |
	aCreateOperation isRefused ifTrue: [ ^ aCreateOperation ].
	aQueue := aCreateOperation workSession queue.
	(aQueue isNew: aCreateOperation)
		ifFalse: [ ^ aQueue submit: aCreateOperation gate: [ nil ] ].
	theProblems := aRequest validate.
	theProblems
		ifNotEmpty: [ aCreateOperation
				refuse: ('; ' join: (theProblems collect: [ :each | each text ])).
			^ aCreateOperation ].
	aCreateOperation requestedBy: GtLOperationRequester value.
	catalog add: aCreateOperation workSession.
	^ aQueue submit: aCreateOperation gate: [ nil ]
]

{ #category : 'activation' }
GtLWorkbench >> deactivateBecause: aReason [
	"Until the activation lifts it, the queue admits nothing, no image spawns, the monitor does not run and I do not activate: an open tool or an operation that was running cannot act for a disabled workbench. The open tools show aReason."

	[ monitor stop ] ensure: [ self lease withdrawBecause: aReason ].
	self announcer announce: (GtLWorkbenchDeactivated workbench: self)
]

{ #category : 'activation' }
GtLWorkbench >> deactivatingReason [
	self lease isBeingWithdrawn ifFalse: [ ^ nil ].
	^ 'the workbench is being disabled in this image: only the shutdowns of its quit policy are admitted'
]

{ #category : 'activation' }
GtLWorkbench >> deactivationReason [
	^ self lease withdrawalReason ifNil: [ self deactivatingReason ]
]

{ #category : 'deprecated' }
GtLWorkbench >> defaultClaudeConfigDirectory [
	^ self defaultClaudeFolder
]

{ #category : 'claude' }
GtLWorkbench >> defaultClaudeFolder [
	"The Claude folder a new request for Claude Code and the manager agent start from (the setting claudeFolder): nil for Claude's default."

	^ GtLClaudeFolder storedPathOf: settings claudeFolder home: self agentHome
]

{ #category : 'accessing' }
GtLWorkbench >> defaultProfile [
	^ self profiles first
]

{ #category : 'api' }
GtLWorkbench >> deleteUnusedSince: aDateAndTime [
	^ (self unusedSince: aDateAndTime)
		collect: [ :each | each deleteUnlessItLosesWork ]
]

{ #category : 'activation' }
GtLWorkbench >> endedRunOfEnvironmentFile: aFile [
	"Files are named <work session>-<launch id>.env."

	self workSessions
		do: [ :aWorkSession | 
			| aPrefix |
			aPrefix := aWorkSession name , '-'.
			(aFile basename beginsWith: aPrefix)
				ifTrue: [ (aWorkSession
						runWithLaunchId: (aFile basenameWithoutExtension allButFirst: aPrefix size))
						ifNotNil: [ :aRun | (aRun hasEnded or: [ aRun isPending ]) ifTrue: [ ^ aRun ] ] ] ].
	^ nil
]

{ #category : 'accessing' }
GtLWorkbench >> environment [
	^ environment
]

{ #category : 'form choices' }
GtLWorkbench >> exampleFormChoiceClasses [
	^ exampleFormChoiceClasses ifNil: [ #() ]
]

{ #category : 'form choices' }
GtLWorkbench >> exampleFormChoiceClasses: aCollectionOfClasses [
	"Only the examples' workbenches offer extension classes that exist for the examples."

	exampleFormChoiceClasses := aCollectionOfClasses
]

{ #category : 'setup types' }
GtLWorkbench >> exampleSetupTypeClassesOf: anAgentKindClass [
	^ anAgentKindClass setupTypeRoot
		ifNil: [ #() ]
		ifNotNil: [ :aRoot | 
			((self formChoiceClassesUnder: aRoot)
				select: [ :each | each isOfferedOnlyInExamples ]) asArray ]
]

{ #category : 'categories' }
GtLWorkbench >> foldCategory: aName collapsed: aBoolean [
	"Folds or unfolds a category of the Sessions list; every list of this workbench follows. Only the lease holder writes the fold into categories.json: another manager, or one that cannot read the file, folds in memory, from the folds it shows, and answers why."

	| aReason theFolds |
	aReason := self
			changeCategories: [ :theCategories | theCategories fold: aName collapsed: aBoolean ].
	aReason ifNil: [ ^ nil ].
	theFolds := self categories collapsedNames asSet.
	aBoolean
		ifTrue: [ theFolds add: aName ]
		ifFalse: [ theFolds remove: aName ifAbsent: [ nil ] ].
	foldsInMemory := theFolds.
	self announceCategoriesChanged.
	^ aReason
]

{ #category : 'accessing' }
GtLWorkbench >> forgetNewSessionDraft: aRequest [
	newSessionDraft == aRequest ifTrue: [ newSessionDraft := nil ]

]

{ #category : 'activation' }
GtLWorkbench >> forgetWhatWasReadFromDisk [
	"An earlier version of this code may have made the work sessions, their conversations and journals, the settings, the journal and the lists of conversations to continue, and this code may have been loaded while I was disabled: they are read again, the rows by the next scan, and the monitor probes them at its next tick. The open tools keep me, and the scan announces the new rows."

	settings := self readSettings.
	catalog := GtLWorkSessionCatalog workbench: self.
	journal := nil.
	continuableConversations := nil.
	monitor probeAtTheNextTick
]

{ #category : 'form choices' }
GtLWorkbench >> formChoiceClassesUnder: aClass [
	"Every registered class under aClass this workbench offers: a class that exists only for the examples only where the workbench names it."

	^ (GtLFormChoices classesUnder: aClass)
		select: [ :each | self offersFormChoiceClass: each ]
]

{ #category : 'form choices' }
GtLWorkbench >> formChoicesUnder: aClass [
	"The choices of the New session form and of its pages, as choice -> label: every registered class this workbench offers."

	^ (self formChoiceClassesUnder: aClass)
		collect: [ :each | each new formChoice -> each formLabel ]
]

{ #category : 'formats' }
GtLWorkbench >> formatMigrationBackupDirectory [
	"One folder per manager run for the files it migrates: backups/format-migration-<stamp>, the relative paths of the files under the root kept inside."

	^ formatMigrationBackupDirectory
		ifNil: [ formatMigrationBackupDirectory := layout backupsDirectory
					/ ('format-migration-' , (environment idGenerator stampOf: environment now)) ]
]

{ #category : 'formats' }
GtLWorkbench >> formatMigrationBackupOf: aFile [
	"Where a durable file of an older format is copied once, before this manager first writes it in the current format; nil for a file outside the root, whose owner keeps the copy."

	(layout root contains: aFile) ifFalse: [ ^ nil ].
	^ self formatMigrationBackupDirectory resolve: (aFile relativeTo: layout root)
]

{ #category : 'formats' }
GtLWorkbench >> formatMigrationBackupOf: aFile outside: aDirectory [
	^ (self formatMigrationBackupOf: aFile)
		ifNil: [ aDirectory / self formatMigrationBackupDirectory basename / aFile basename ]
]

{ #category : 'views' }
GtLWorkbench >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Actions';
		tooltip: 'Workbench actions: new session, stop all, delete the unused work sessions, add a checkpoint';
		icon: BrGlamorousVectorIcons hamburger;
		id: #'workbench-actions';
		priority: 5;
		menuItemsForObject: self fromTarget: GtLWorkbenchActionTarget
]

{ #category : 'views' }
GtLWorkbench >> gtAddCheckpointActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Add a checkpoint';
		id: #'workbench-add-checkpoint';
		priority: 40;
		menuItemGroup: (self class menuGroupNamed: #Code);
		menuItemPreview: [ self nextCheckpointName ];
		action: [ self addCheckpointNamed: self nextCheckpointName ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtCheckpointsFor: aView [
	<gtView>
	^ aView forward
		title: 'Checkpoints';
		priority: 60;
		question: 'Which points of this image''s Epicea log can I send or sync the changes after?';
		object: [ self checkpoints ];
		view: #gtCheckpointsFor:;
		actionButtonIcon: BrGlamorousVectorIcons add
			id: #addCheckpoint
			tooltip: 'Add a checkpoint at the current Epicea head'
			action: [ :aButton :aTab | 
				self addCheckpointNamed: self nextCheckpointName.
				aTab viewContentElement phlow syncUpdate ]
]

{ #category : 'views' }
GtLWorkbench >> gtContinueConversationActionFor: anAction [
	<gtAction>
	^ anAction dropdown
		target: GtLWorkbenchActionTarget;
		label: 'Continue a conversation…';
		id: #'workbench-continue-conversation';
		priority: 11;
		menuItemGroup: (self class menuGroupNamed: #Sessions);
		menuDisable: [ self isReadOnly or: [ self newSessionDraft continuableConversations isNil ] ];
		menuItemPreview: [ self isReadOnly
				ifTrue: [ self menuReadOnlyText ]
				ifFalse: [ self newSessionDraft continuableConversations
						ifNil: [ 'the agent continues none' ]
						ifNotNil: [ :theConversations | theConversations label ] ] ];
		content: [ :anActionElement :aTargetElement :anExplicitMenu | GtLWorkSessionRequestElement continuingDropdownOn: self menu: anExplicitMenu ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtDefaultInspectorTool [
	^ GtPhlowCompositeTool new
		addTool: (GtLWorkbenchPhlowTool forWorkbench: self);
		addTool: super gtDefaultInspectorTool;
		name: 'Agent Workbench'
]

{ #category : 'views' }
GtLWorkbench >> gtDeleteUnusedActionFor: anAction [
	<gtAction>
	^ anAction dropdown
		target: GtLWorkbenchActionTarget;
		label: 'Delete unused sessions…';
		id: #'workbench-delete-unused';
		priority: 30;
		menuItemGroup: (self class menuGroupNamed: #Removal);
		content: [ :anActionElement :aTargetElement :anExplicitMenu | GtLDeleteUnusedElement new workbench: self ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtFormatsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Formats';
		priority: 80;
		question: 'Which files does the workbench version, at which version, with which steps from older versions, and what happens to a file a newer workbench wrote?';
		items: [ GtLFileFormat declaredFormats ];
		column: 'File' text: [ :each | each name ];
		column: 'Kind'
			text: [ :each | each kind ]
			width: 70;
		column: 'Version'
			text: [ :each | each version printString ]
			width: 60;
		column: 'Steps'
			text: [ :each | each stepsDescription ]
			width: 330;
		column: 'A newer file' text: [ :each | each newerFilePolicy ];
		send: [ :each | each ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtJournalFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Journal';
		priority: 70;
		question: 'What happened in all the work sessions of this workbench, including the deleted ones, newest first: which operation started, which step ended how, which changes no operation made, and which lines of the workbench''s journal could not be read or written?';
		items: [ self journalRows ];
		column: 'Time'
			text: [ :each | each timeText ]
			width: 130;
		column: 'Work session'
			text: [ :each | each workSessionName ]
			width: 180;
		column: 'Event'
			text: [ :each | each eventText ]
			width: 120;
		column: 'Operation'
			text: [ :each | each operationText ]
			width: 120;
		column: 'What' text: [ :each | each whatText ];
		send: [ :each | each objectToOpen ];
		updateWhen: GtLWorkbenchSessionsChanged , GtLWorkSessionChanged
			in: [ self announcer ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtLayoutFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Layout';
		priority: 50;
		question: 'Where does the workbench keep its files, and what decided its root?';
		items: [ {'Root' -> layout root.
				'Root decided by' -> self rootOriginText.
				'Sessions' -> layout sessionsDirectory.
				'Agent folders' -> layout agentsDirectory.
				'Downloads' -> layout downloadsDirectory.
				'Exports' -> layout exportsDirectory.
				'Hook registry' -> layout registryDirectory.
				'Settings' -> layout settingsFile.
				'Backups of older formats' -> layout backupsDirectory.
				'Manager agent folder' -> self managerAgentFolder} ];
		column: 'Role'
			text: [ :each | each key ]
			width: 160;
		column: 'Location'
			text: [ :each | 
				each value
					ifNil: [ '' ]
					ifNotNil: [ :aValue | aValue isString ifTrue: [ aValue ] ifFalse: [ aValue fullName ] ] ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtListFor: aView [
	<gtView>
	^ aView explicit
		title: 'Sessions';
		priority: 10;
		question: 'Which work sessions exist and what state is each in? Select one to open it in the next pane.';
		stencil: [ GtLWorkbenchListElement new
				workbench: self;
				hMatchParent;
				yourself ]
]

{ #category : 'actions' }
GtLWorkbench >> gtLogInManagerAgentActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Log in Claude Code for the manager agent';
		id: #'workbench-log-in-manager-agent';
		priority: 52;
		menuItemGroup: (self class menuGroupNamed: #'Manager agent');
		menuDisable: [ self managerAgent claudeLoginRefusal notNil ];
		menuItemPreview: [ self managerAgent claudeLoginRefusal
				ifNil: [ 'Terminal with /login into the Claude folder '
						, self managerAgent claudeLogin folderName ]
				ifNotNil: [ :aReason | self menuReasonOf: aReason ] ];
		action: [ self managerAgent claudeLogin ifNotNil: [ :aLogin | aLogin open ] ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtMonitorFor: aView [
	<gtView>
	^ aView forward
		title: 'Monitor';
		priority: 40;
		question: 'Is the monitor running, and which errors did it meet?';
		object: [ monitor ];
		view: #gtMonitorFor:
]

{ #category : 'views' }
GtLWorkbench >> gtNewSessionActionFor: anAction [
	<gtAction>
	^ anAction dropdown
		target: GtLWorkbenchActionTarget;
		label: 'New session…';
		id: #'workbench-new-session';
		priority: 10;
		menuItemGroup: (self class menuGroupNamed: #Sessions);
		menuDisable: [ self isReadOnly ];
		menuItemPreview: [ self isReadOnly ifTrue: [ self menuReadOnlyText ] ifFalse: [ '' ] ];
		content: [ :anActionElement :aTargetElement :anExplicitMenu | 
			GtLWorkSessionRequestElement
				dropdownOn: self newSessionDraft
				menu: anExplicitMenu ]
]

{ #category : 'actions' }
GtLWorkbench >> gtOpenManagerAgentActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Open the manager agent';
		id: #'workbench-open-manager-agent';
		priority: 51;
		menuItemGroup: (self class menuGroupNamed: #'Manager agent');
		menuDisable: [ self managerAgent refusalReason notNil ];
		menuItemPreview: [ self menuReasonOf: self managerAgent refusalReason ];
		action: [ self managerAgent open ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtPortsFor: aView [
	<gtView>
	^ aView forward
		title: 'Ports';
		priority: 30;
		question: 'Which ports are claimed, by which work session, and why?';
		object: [ portAllocator ];
		view: #gtPortsFor:
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtProfilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Profiles';
		priority: 20;
		question: 'Which profiles can a new work session start from, and what does each set up?';
		items: [ self profiles ];
		column: 'Name'
			text: [ :each | each name ]
			width: 260;
		column: 'Agent'
			text: [ :each | each template agentKind ifNil: [ 'none' ] ifNotNil: [ :aKind | aKind label ] ]
			width: 100;
		column: 'Description' text: [ :each | each description ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtQuitPolicyFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Quit policy';
		priority: 65;
		question: 'What happens to the running work sessions when this manager image quits?';
		items: [ settings quitPolicyToggles ];
		column: 'Setting' text: [ :each | each key ];
		column: 'On'
			stencil: [ :each | 
				BrCheckbox new
					aptitude: BrGlamorousCheckboxAptitude;
					id: each value;
					checked: (settings perform: each value);
					whenCheckedDo: [ self setting: each value to: true ];
					whenUncheckedDo: [ self setting: each value to: false ] ]
			width: 40
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtResourcesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Resources';
		priority: 35;
		question: 'What does each work session cost: memory of its image process and disk of its session folder?';
		items: [ self workSessions ];
		column: 'Work session'
			text: [ :each | each title ]
			width: 180;
		column: 'Folder'
			text: [ :each | each name ]
			width: 110;
		column: 'Image'
			text: [ :each | each status state label ]
			width: 140;
		column: 'Memory'
			text: [ :each | 
				each resources
					ifNil: [ self class notMeasuredText ]
					ifNotNil: [ :theResources | theResources rssText ] ]
			width: 90;
		column: 'Disk'
			text: [ :each | 
				each resources
					ifNil: [ self class notMeasuredText ]
					ifNotNil: [ :theResources | theResources diskText ] ]
			width: 90;
		column: 'Measured'
			text: [ :each | 
				each resources
					ifNil: [ '' ]
					ifNotNil: [ :theResources | theResources measuredAt asTime print24 ] ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtRestoreFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Restore';
		priority: 18;
		question: 'For every conversation of every work session: what is it about, and how do I continue it in a terminal (the user''s session overview page, derived from the descriptors)?';
		updateWhen: GtLWorkbenchSessionsChanged , GtLWorkSessionChanged
			in: [ self announcer ];
		items: [ self restoreEntries ];
		column: 'Title'
			text: [ :each | each title ]
			width: 140;
		column: 'About'
			text: [ :each | each about ]
			width: 180;
		column: 'Resume in a terminal' text: [ :each | each resumeLine ];
		column: ''
			stencil: [ :each :anIndex | 
				BrButton new
					aptitude: BrGlamorousButtonWithIconAptitude;
					beSmallSize;
					icon: BrGlamorousVectorIcons clipboard;
					label: 'Copy the resume line';
					id: ('copy-resume-' , anIndex printString) asSymbol;
					action: [ each copyResumeLine ] ]
			width: 40;
		column: 'Transcript' text: [ :each | each transcriptText ];
		send: [ :each | each workSession ]
]

{ #category : 'actions' }
GtLWorkbench >> gtServeManagerToolsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Serve manager tools on port ' , self managerService proposedPort printString;
		id: #'workbench-serve-manager-tools';
		priority: 50;
		menuItemGroup: (self class menuGroupNamed: #'Manager agent');
		menuDisable: [ self isReadOnly or: [ self managerService isRunning ] ];
		menuItemPreview: [ self managerService isRunning
				ifTrue: [ 'serving on port ' , self managerService port printString ]
				ifFalse: [ self isReadOnly ifTrue: [ 'read-only' ] ifFalse: [ '' ] ] ];
		action: [ self managerService startOnPort: self managerService proposedPort ]
]

{ #category : 'views' }
GtLWorkbench >> gtSettingsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Settings';
		priority: 55;
		question: 'How is this workbench configured, what does each setting change, and what does the user change in settings.json?';
		items: [ GtLWorkbenchSettings all select: [ :each | each isShownIn: self ] ];
		column: 'Setting'
			stencil: [ :each | GtLSettingEditorElement labelCellFor: each ]
			width: 360;
		column: 'Value'
			stencil: [ :each | GtLSettingEditorElement setting: each workbench: self ];
		updateWhen: GtLWorkbenchSettingsChanged in: [ self announcer ]
]

{ #category : 'views' }
GtLWorkbench >> gtStopAllActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Stop all…';
		id: #'workbench-stop-all';
		priority: 20;
		menuItemGroup: (self class menuGroupNamed: #Sessions);
		menuDisable: [ self stopAllRefusal notNil ];
		menuItemPreview: [ self stopAllRefusal ifNil: [ '' ] ];
		action: [ :anElement | anElement phlow spawnObject: (GtLStopAll workbench: self) ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtStrategyTypesFor: aView [
	<gtView>
	^ aView forward
		title: 'Strategy types';
		priority: 81;
		question: 'Which name does each persisted strategy have in the files, and which older names does it still read?';
		object: [ GtLStrategyTypes new ];
		view: #gtTypesFor:
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtWorkSessionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Table';
		priority: 15;
		question: 'Which work sessions exist, in which state, what does each agent do now, how much context and how many output tokens has it used, and which sessions are older than the manager?';
		items: [ self workSessions ];
		column: ''
			stencil: [ :each | 
				GtLWorkSessionBarElement new
					appearance: each appearance;
					constraintsDo: [ :c | c vertical exact: 18 ];
					yourself ]
			width: 14;
		column: 'Title'
			text: [ :each | each title ]
			width: 160;
		column: 'Status'
			stencil: [ :each | GtLGlanceStatusBadgeElement new status: each glanceStatus ]
			width: 110;
		column: 'Image'
			text: [ :each | each status imageLabel ]
			width: 220;
		column: 'Now' text: [ :each | each nowDisplayText ];
		column: 'Context'
			text: [ :each | 
				(self activityNumberAt: 'contextSize' of: each)
					ifNil: [ '—' ]
					ifNotNil: [ :aSize | GtLWorkSessionCard contextSizeText: aSize ] ]
			width: 90;
		column: 'Output tokens'
			text: [ :each | 
				(self activityNumberAt: 'outputTokens' of: each)
					ifNil: [ '—' ]
					ifNotNil: [ :aNumber | GtLWorkSessionCard compact: aNumber ] ]
			width: 90;
		column: 'Version'
			text: [ :each | each versionComparison tableText ]
			width: 200;
		column: 'Ports'
			text: [ :each | each portsText ]
			width: 140;
		column: 'Created'
			text: [ :each | each createdDate ifNil: [ '' ] ]
			width: 90;
		updateWhen: GtLWorkbenchSessionsChanged , GtLWorkSessionChanged
			in: [ self announcer ]
]

{ #category : 'claude' }
GtLWorkbench >> importBedrockSettingsFrom: aFileOrFolder [
	"The Bedrock part of the Claude settings of a folder Claude Code already runs through Bedrock in (the folder, its .claude folder or one settings file) becomes the workbench's Bedrock settings. Answers the reason when refused: settings without Bedrock values, or that turn Bedrock off."

	| theSettings aSetup aSwitch |
	theSettings := [ GtLBedrockClaudeSetup claudeSettingsIn: aFileOrFolder ]
			on: Error
			do: [ :anError | 
				^ 'cannot read the Claude settings of ' , aFileOrFolder fullName , ': '
					, anError messageText ].
	aSwitch := (theSettings at: 'env' ifAbsent: [ Dictionary new ])
			at: 'CLAUDE_CODE_USE_BEDROCK'
			ifAbsent: [ nil ].
	(aSwitch notNil and: [ (GtLClaudeSettingsEntry isOn: aSwitch) not ])
		ifTrue: [ ^ 'the Claude settings of ' , aFileOrFolder fullName , ' turn Bedrock off' ].
	aSetup := GtLBedrockClaudeSetup fromClaudeSettings: theSettings.
	aSetup hasValues
		ifFalse: [ ^ 'no Bedrock settings (AWS profile, region, model ids, login refresh) in the Claude settings of '
				, aFileOrFolder fullName ].
	^ self useBedrockSettingsOf: aSetup
]

{ #category : 'testing' }
GtLWorkbench >> isActive [
	"Whether a manager activated me: my monitor runs or I hold the lease."

	^ monitor isRunning or: [ self lease state = #held ]
]

{ #category : 'categories' }
GtLWorkbench >> isCategoryCollapsed: aName [
	^ self categories isCollapsed: aName
]

{ #category : 'activation' }
GtLWorkbench >> isDeactivated [
	^ self lease isWithdrawn
]

{ #category : 'testing' }
GtLWorkbench >> isReadOnly [
	^ self mayWrite not
]

{ #category : 'accessing' }
GtLWorkbench >> journal [
	^ journal ifNil: [ journal := GtLWorkbenchJournal workbench: self ]
]

{ #category : 'accessing' }
GtLWorkbench >> journalLines [
	"Every work session's journal lines, each with the name of its work session, and the workbench's own lines (a deleted work session keeps its name), newest first. Lines of the same time keep their order in the file, the last first."

	^ self journalLinesWith: self journal readLines
]

{ #category : 'accessing' }
GtLWorkbench >> journalLinesWith: theWorkbenchLines [
	"As journalLines, with the lines of the workbench's own journal already read."

	| theLines |
	theLines := OrderedCollection new.
	self workSessions
		do: [ :aWorkSession | 
			aWorkSession journal readLines
				do: [ :each | theLines add: aWorkSession name -> each ] ].
	theWorkbenchLines
		do: [ :each | theLines add: (each at: 'name' ifAbsent: [ 'workbench' ]) -> each ].
	^ theLines reversed asArray
		sort: [ :a :b | (self timeOfJournalLine: a value) >= (self timeOfJournalLine: b value) ]
]

{ #category : 'accessing' }
GtLWorkbench >> journalRows [
	"The rows of the Journal view: the problems of one read of the workbench's journal and of its failed writes first, then the journalLines."

	| theWorkbenchLines theProblems |
	theWorkbenchLines := self journal readLines.
	theProblems := self journal problems.
	^ (theProblems
		collect: [ :each | GtLWorkbenchJournalProblemRow journal: self journal text: each ])
		, ((self journalLinesWith: theWorkbenchLines)
				collect: [ :each | GtLWorkbenchJournalLineRow workSessionName: each key line: each value ])
]

{ #category : 'accessing' }
GtLWorkbench >> knownMcpServers [
	"The servers client code defines with a fixed configuration, which the New session form lists with a checkbox; those that exist for the examples only on workbenches that name them."

	^ (GtLMcpServerConfiguration knownServerClasses
		select: [ :each | self offersFormChoiceClass: each ])
		collect: [ :each | each default ]
]

{ #category : 'accessing' }
GtLWorkbench >> layout [
	^ layout
]

{ #category : 'accessing' }
GtLWorkbench >> lease [
	"The holder id is random, not from the id generator: it must differ between two workbenches of one image and not shift the ids examples expect."

	^ lease
		ifNil: [ lease := GtLWorkbenchLease workbench: self holderId: UUID new asString36 ]
]

{ #category : 'accessing' }
GtLWorkbench >> lepiterDatabase [
	"Where instructions pages are found: the current logical database unless one was set."

	^ lepiterDatabase ifNil: [ LeDatabasesRegistry defaultLogicalDatabase ]

]

{ #category : 'accessing' }
GtLWorkbench >> lepiterDatabase: aDatabase [
	lepiterDatabase := aDatabase

]

{ #category : 'activation' }
GtLWorkbench >> liftDeactivation [
	"A deactivated workbench holds nothing that is not on disk: what it read from there is read again (forgetWhatWasReadFromDisk) before the activation that follows scans."

	| wasDeactivated |
	wasDeactivated := self isDeactivated.
	wasDeactivated ifTrue: [ self forgetWhatWasReadFromDisk ].
	self lease liftWithdrawal.
	wasDeactivated
		ifTrue: [ self announcer announce: (GtLWorkbenchDeactivationLifted workbench: self) ]
]

{ #category : 'manager' }
GtLWorkbench >> managerAgent [
	^ GtLManagerAgent workbench: self
]

{ #category : 'manager' }
GtLWorkbench >> managerAgentFolder [
	"A workbench whose root is not on the disk keeps the default folder on the root's file system, under its environment's home: an example that forgets to set the folder never writes into the real home."

	^ settings managerAgentFolder
		ifNil: [ (layout hasDefaultManagerAgentFolder
				and: [ layout root fileSystem isDiskFileSystem not ])
				ifTrue: [ layout root fileSystem
						referenceTo: (environment agentHome / 'gt' / 'Claude-manager') path ]
				ifFalse: [ layout managerAgentFolder ] ]
		ifNotNil: [ :aName | layout root fileSystem referenceTo: aName ]
]

{ #category : 'manager' }
GtLWorkbench >> managerAgentFolder: aDirectory [
	"Answers why settings.json was not written, or nil."

	settings managerAgentFolder: aDirectory fullName.
	^ self saveSettings
]

{ #category : 'manager' }
GtLWorkbench >> managerService [
	^ managerService ifNil: [ managerService := GtLManagerService workbench: self ]
]

{ #category : 'accessing' }
GtLWorkbench >> managerVersion [
	^ GtLInstallationVersion of: environment managerDirectory
]

{ #category : 'testing' }
GtLWorkbench >> mayWrite [
	"Descriptors, records, measurements and settings are written only by the lease holder."

	^ self lease allowsWriting
]

{ #category : 'actions' }
GtLWorkbench >> menuReadOnlyText [
	"Beside a disabled New session or Continue item: the whole reason while the workbench is disabled in this image, since it says how to enable it; else 'read-only', whose reason the tool's note gives."

	^ (self lease isWithdrawn or: [ self lease isBeingWithdrawn ])
		ifTrue: [ self readOnlyReason ]
		ifFalse: [ 'read-only' ]
]

{ #category : 'menu' }
GtLWorkbench >> menuReasonOf: aReasonOrNil [
	"A refusal beside a disabled item of the Actions menu, short enough to read there: its first clause, up to the first colon and space, so that a time or a path stays whole; empty for none."

	^ aReasonOrNil
		ifNil: [ '' ]
		ifNotNil: [ :aReason | 
			| anEnd |
			anEnd := aReason indexOfSubCollection: ': '.
			(anEnd = 0 ifTrue: [ aReason ] ifFalse: [ aReason first: anEnd - 1 ])
				trimBoth ]
]

{ #category : 'accessing' }
GtLWorkbench >> monitor [
	^ monitor
]

{ #category : 'api' }
GtLWorkbench >> newRequest [
	^ GtLWorkSessionRequest workbench: self profile: self defaultProfile
]

{ #category : 'accessing' }
GtLWorkbench >> newSessionDraft [
	"The request of the New session form, kept until it is created: closing the form, to edit its instructions page for instance, loses nothing."

	^ newSessionDraft ifNil: [ newSessionDraft := self newRequest ]

]

{ #category : 'accessing' }
GtLWorkbench >> newSessionFormExtent [
	^ newSessionFormExtent ifNil: [ 920 @ 720 ]

]

{ #category : 'accessing' }
GtLWorkbench >> newSessionFormExtent: aPoint [
	newSessionFormExtent := aPoint

]

{ #category : 'code transfer' }
GtLWorkbench >> nextCheckpointName [
	^ 'Checkpoint ' , (self checkpoints all size + 1) printString
]

{ #category : 'activation' }
GtLWorkbench >> notActivatedReason [
	"Why activate left me inactive: I am deactivated, or another live manager holds my root's lease (one manager per root)."

	^ 'not activated: '
		, (self deactivationReason
				ifNil: [ (self lease readOnlyReason ifNil: [ GtLWorkbenchLease anotherManagerText ])
						, '; one manager per root: quit the other manager, or activate again once its lease is stale' ])
]

{ #category : 'activation' }
GtLWorkbench >> noteActivationRefused [
	monitor noteError: self notActivatedReason
]

{ #category : 'setup types' }
GtLWorkbench >> offeredSetupTypeChoicesOf: anAgentKindClass [
	"As offeredChoicesOf: answers them, choice -> label."

	^ (self offeredSetupTypeClassesOf: anAgentKindClass)
		collect: [ :each | each new formChoice -> each formLabel ]
]

{ #category : 'setup types' }
GtLWorkbench >> offeredSetupTypeClassesOf: anAgentKindClass [
	"The setup types this workbench offers for that agent kind: those its setting lists and the kind knows, in the setting's order (the first is the type of a new request), then those that exist only for the examples, where the workbench names them."

	| theKnown |
	theKnown := anAgentKindClass setupTypeClasses.
	^ ((settings setupTypesOf: anAgentKindClass)
		collect: [ :aName | theKnown detect: [ :each | each new formChoice = aName ] ifNone: [ nil ] ]
		thenSelect: [ :each | each notNil ]) asArray
		, (self exampleSetupTypeClassesOf: anAgentKindClass)
]

{ #category : 'form choices' }
GtLWorkbench >> offersFormChoiceClass: aClass [
	"A class that exists only for the examples is offered on the workbenches that name it."

	^ aClass isOfferedOnlyInExamples not
		or: [ self exampleFormChoiceClasses includes: aClass ]
]

{ #category : 'setup types' }
GtLWorkbench >> offersSetupTypeClass: aSetupTypeClass [
	^ (self offeredSetupTypeClassesOf: aSetupTypeClass agentKindClass)
		includes: aSetupTypeClass
]

{ #category : 'accessing' }
GtLWorkbench >> palette [
	^ palette
]

{ #category : 'accessing' }
GtLWorkbench >> portAllocator [
	^ portAllocator
]

{ #category : 'printing' }
GtLWorkbench >> printOn: aStream [
	aStream
		nextPutAll: 'Workbench at ';
		nextPutAll: layout root fullName;
		nextPutAll: ' (';
		print: self workSessions size;
		nextPutAll: ' work sessions)'
]

{ #category : 'accessing' }
GtLWorkbench >> privateDirectory [
	"One directory per workbench root inside the environment's private directory (files with secret values), so two workbenches of the user never read, match or sweep each other's agent environment files."

	^ environment privateDirectory
		/ ('root-' , ((SHA256 hashMessage: layout root fullName) hex first: 16))
]

{ #category : 'accessing' }
GtLWorkbench >> profileNamed: aString [
	^ self profiles
		detect: [ :each | each name = aString ]
		ifNone: [ self error: 'no profile named ' , aString ]
]

{ #category : 'accessing' }
GtLWorkbench >> profiles [
	"The profiles added to me, the latest first, then those of the <gtLWorkbenchProfile: n> methods loaded now, client ones included."

	^ profiles , self builtInProfiles
]

{ #category : 'categories' }
GtLWorkbench >> put: aWorkSession intoCategory: aName [
	^ self
		changeCategories: [ :theCategories | theCategories put: aWorkSession into: aName ]
]

{ #category : 'profiles' }
GtLWorkbench >> quickStartProfile [
	^ self profiles
		detect: [ :each | each isForQuickStart ]
		ifNone: [ self defaultProfile ]
]

{ #category : 'accessing' }
GtLWorkbench >> readOnlyReason [
	"Why this manager writes nothing, the one text every refusal shows, without a prefix of its own: it is deactivating, or another GT image manages its sessions (GtLWorkbenchLease>>#readOnlyReason); nil while it may write."

	^ self deactivatingReason ifNil: [ self lease readOnlyReason ]
]

{ #category : 'accessing' }
GtLWorkbench >> readOnlyRefusal [
	"What a refused change of this manager says: read-only, and why, while another GT image manages the sessions (readOnlyReason, which owns the reason); a workbench that is disabled or deactivating says only that; nil while it may write."

	^ self readOnlyReason
		ifNotNil: [ :aReason | 
			(self deactivatingReason isNil and: [ self lease isWithdrawn not ])
				ifTrue: [ 'read-only: ' , aReason ]
				ifFalse: [ aReason ] ]
]

{ #category : 'settings' }
GtLWorkbench >> readSettings [
	| aFile |
	aFile := self settingsFile.
	^ aFile exists
		ifTrue: [ GtLWorkbenchSettings fromReading: aFile read ]
		ifFalse: [ GtLWorkbenchSettings new ]
]

{ #category : 'api' }
GtLWorkbench >> refresh [
	"A scan, then probes in the background: a UI or MCP request never waits for a channel or a port."

	catalog scan.
	monitor probeAllInBackground.
	^ self workSessions
]

{ #category : 'conversations' }
GtLWorkbench >> refreshContinuableConversations [
	"After a Create that brought a conversation in, and after a Delete: the lists read so far are read again."

	continuableConversations
		ifNotNil: [ :theLists | theLists do: [ :each | each isRead ifTrue: [ each refresh ] ] ]
]

{ #category : 'categories' }
GtLWorkbench >> refusalToChange: theCategories [
	"Only the lease holder writes categories.json, and never over a file it could not read."

	self mayWrite ifFalse: [ ^ self readOnlyRefusal asString ].
	^ theCategories readProblem
		ifNotNil: [ :aProblem | 'categories cannot change: ' , aProblem ]
]

{ #category : 'accessing' }
GtLWorkbench >> registry [
	^ registry
]

{ #category : 'categories' }
GtLWorkbench >> removeCategory: aName [
	^ self changeCategories: [ :theCategories | theCategories remove: aName ]
]

{ #category : 'catalog' }
GtLWorkbench >> removeWorkSession: aWorkSession [
	"Delete frees the work session's ports and forgets its category."

	catalog remove: aWorkSession.
	portAllocator releaseAllOf: aWorkSession name.
	self
		changeCategories: [ :theCategories | theCategories forget: aWorkSession name ]
]

{ #category : 'categories' }
GtLWorkbench >> renameCategory: anOldName to: aNewName [
	^ self
		changeCategories: [ :theCategories | theCategories rename: anOldName to: aNewName ]
]

{ #category : 'activation' }
GtLWorkbench >> resetAfterImageStart [
	"The objects of a snapshot in a new VM session: the saved monitor process stops, the lease is a new one, not asked for yet, and the environment reads the machine again. A workbench saved while deactivated reads again what it read from disk, as liftDeactivation does, since its new lease is no longer withdrawn."

	[ monitor stop ] on: Error do: [ :anError | anError return: nil ].
	self isDeactivated ifTrue: [ self forgetWhatWasReadFromDisk ].
	lease := nil.
	environment resetAfterImageStart
]

{ #category : 'agent environment' }
GtLWorkbench >> resolvedAgentEnvironmentFor: aSpec [
	"The values of the entries that are passed. Every agent the workbench starts gets its environment from here."

	| aDictionary |
	aDictionary := OrderedDictionary new.
	(self agentEnvironmentEntriesFor: aSpec)
		do: [ :each | each isPassed ifTrue: [ aDictionary at: each name put: each value ] ].
	^ aDictionary
]

{ #category : 'accessing' }
GtLWorkbench >> restoreEntries [
	"Every conversation of every work session, the latest of each work session first."

	^ self workSessions
		flatCollect: [ :aWorkSession | 
			aWorkSession conversations reversed
				collect: [ :aConversation | GtLRestoreEntry workSession: aWorkSession conversation: aConversation ] ]
]

{ #category : 'accessing' }
GtLWorkbench >> rootOriginText [
	"The image's workbench says what decided its folder (GtLWorkbenchRootChoice); one it replaced says why it is deactivated (where the image's workbench went); another was made on its root by a script or an example."

	^ (GtLWorkbenchActivation enablement decidesAbout: self)
		ifTrue: [ GtLWorkbenchActivation enablement rootChoice originText ]
		ifFalse: [ self deactivationReason
				ifNil: [ 'made on it by a script or an example (GtLWorkbench root:environment:)' ] ]
]

{ #category : 'settings' }
GtLWorkbench >> saveSettings [
	"Answers why settings.json is not written, or nil: only the lease holder writes it, and never over the file of a newer workbench, which the settings keep as their readProblem."

	| aFile |
	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	settings readProblem ifNotNil: [ :aProblem | ^ aProblem ].
	aFile := self settingsFile
			reading: settings formatReading;
			backupFile: (self formatMigrationBackupOf: layout settingsFile);
			yourself.
	aFile write: settings asDictionary.
	settings formatReading: aFile reading.
	^ nil
]

{ #category : 'initialization' }
GtLWorkbench >> setLayout: aLayout environment: anEnvironment [
	layout := aLayout.
	environment := anEnvironment.
	settings := self readSettings.
	portAllocator := GtLPortAllocator workbench: self.
	catalog := GtLWorkSessionCatalog workbench: self.
	monitor := GtLWorkbenchMonitor workbench: self.
	palette := GtLWorkSessionColorPalette default.
	registry := GtLOperationRegistry default.
	capacity := GtLImageCapacity workbench: self.
	spawnMutex := Mutex new.
	categoriesMutex := Mutex new.
	profiles := OrderedCollection new
]

{ #category : 'settings' }
GtLWorkbench >> setting: aSelector to: aBoolean [
	"Answers why settings.json was not written, or nil."

	settings perform: aSelector asMutator with: aBoolean.
	^ self saveSettings
]

{ #category : 'accessing' }
GtLWorkbench >> settings [
	^ settings
]

{ #category : 'settings' }
GtLWorkbench >> settingsFile [
	^ GtLJsonFile on: layout settingsFile format: GtLWorkbenchSettings jsonFormat
]

{ #category : 'locking' }
GtLWorkbench >> spawnCritical: aBlock [
	"One image spawn at a time per workbench: the fresh precondition and the spawn of two work sessions on one installation cannot interleave. A deactivated workbench spawns nothing, also for an operation admitted before."

	^ spawnMutex
		critical: [ self deactivationReason
				ifNotNil: [ :aReason | self error: 'no image is started: ' , aReason ].
			aBlock value ]
]

{ #category : 'accessing' }
GtLWorkbench >> stateCountsText [
	"How many work sessions show each status, in the words of their badges (GtLGlanceStatus), such as 2 Working · 1 Stopped."

	^ ' · '
		join: ((self workSessions collect: [ :each | each glanceStatus label ]) asBag
				sortedCounts collect: [ :each | each key printString , ' ' , each value ])
]

{ #category : 'api' }
GtLWorkbench >> stopAllBlocking [
	"For the quit policy, the UI and the MCP tool (GtLStopAll): answers what is left, the work sessions still busy or alive."

	^ (GtLStopAll workbench: self) run left
]

{ #category : 'accessing' }
GtLWorkbench >> stopAllRefusal [
	"Why Stop all is disabled, or nil."

	self isReadOnly ifTrue: [ ^ 'read-only' ].
	^ (GtLStopAll workbench: self) liveWorkSessions isEmpty
		ifTrue: [ 'no live work session' ]
]

{ #category : 'actions' }
GtLWorkbench >> stopManagerServiceKeepingItsPort [
	managerService ifNotNil: [ :aService | aService stopKeepingThePort ]
]

{ #category : 'activation' }
GtLWorkbench >> sweepAgentEnvironmentFiles [
	"The wrapper deletes the environment file it reads, and a launch that ends without a started agent deletes it too; a manager that stopped during a launch leaves it behind. Only the files of this workbench's runs that ended or never started go, from this workbench's own private directory. Answers what it could not delete."

	| aDirectory theProblems |
	theProblems := OrderedCollection new.
	aDirectory := self privateDirectory.
	(self mayWrite and: [ aDirectory exists ]) ifFalse: [ ^ theProblems ].
	(aDirectory files select: [ :each | each extension = 'env' ])
		do: [ :aFile | 
			(self endedRunOfEnvironmentFile: aFile)
				ifNotNil: [ [ aFile ensureDelete ]
						on: Error
						do: [ :anError | 
							theProblems
								add: 'agent environment file ' , aFile basename , ' not deleted: '
										, anError messageText asString ] ] ].
	^ theProblems
]

{ #category : 'trash' }
GtLWorkbench >> sweepTrash [
	"Finishes what a delete or a refresh left in trash after its commit point: only the lease holder, and never an entry that one of its own running operations still moves. Answers what it could not finish."

	| theProblems |
	theProblems := OrderedCollection new.
	(self mayWrite and: [ layout trashDirectory exists ])
		ifFalse: [ ^ theProblems ].
	layout trashDirectory directories
		do: [ :each | 
			| anEntry |
			anEntry := GtLTrashEntry on: each.
			(anEntry isMovedBy: self)
				ifFalse: [ [ anEntry finishIn: self ]
						on: Error
						do: [ :anError | 
							theProblems
								add: 'trash/' , each basename , ' is not finished: ' , anError messageText asString ] ] ].
	^ theProblems
]

{ #category : 'accessing' }
GtLWorkbench >> terminalApplication [
	"Opens terminals for actions outside a work session's spec, such as a Claude folder's login; ACP profiles have no terminal application of their own."

	^ terminalApplication
		ifNil: [ self environment platform defaultTerminalApplication ]
]

{ #category : 'accessing' }
GtLWorkbench >> terminalApplication: aTerminalApplication [
	terminalApplication := aTerminalApplication
]

{ #category : 'accessing' }
GtLWorkbench >> timeOfJournalLine: aLine [
	^ (GtLTraceEntry timeFrom: (aLine at: 'time' ifAbsent: [ nil ]))
		ifNil: [ DateAndTime epoch ]
]

{ #category : 'categories' }
GtLWorkbench >> toggleCategory: aName [
	"Folds a category the Sessions list shows open, or unfolds one it shows folded."

	^ self foldCategory: aName collapsed: (self isCategoryCollapsed: aName) not
]

{ #category : 'api' }
GtLWorkbench >> unusedAge [
	^ 7 days
]

{ #category : 'api' }
GtLWorkbench >> unusedForAWeek [
	^ self unusedSince: environment now - self unusedAge
]

{ #category : 'api' }
GtLWorkbench >> unusedSince: aDateAndTime [
	"The work sessions whose gate allows Delete and that nobody used since aDateAndTime: their lastUsed, which counts the creation too, is earlier."

	^ self workSessions
		select: [ :each | 
			(each status allows: #delete)
				and: [ each lastUsed notNil and: [ each lastUsed < aDateAndTime ] ] ]
]

{ #category : 'claude' }
GtLWorkbench >> useBedrockSettingsOf: aBedrockSetup [
	"Its profile, region, model ids and login refresh become the workbench's Bedrock settings, for the work sessions created from now on. Answers the reason when refused."

	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	settings
		bedrockSetup: (GtLBedrockClaudeSetup new
				fillFrom: aBedrockSetup;
				yourself).
	^ self saveSettings
]

{ #category : 'settings' }
GtLWorkbench >> usedColorNames [
	^ self workSessions
		collect: [ :each | each appearance ifNotNil: [ :anAppearance | anAppearance colorName ] ]
]

{ #category : 'accessing' }
GtLWorkbench >> workSessionNamed: aString [
	^ self workSessions detect: [ :each | each name = aString ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkbench >> workSessionWithId: aString ifNone: aBlock [
	^ self workSessions detect: [ :each | each id = aString ] ifNone: aBlock
]

{ #category : 'accessing' }
GtLWorkbench >> workSessions [
	^ catalog workSessions
]
