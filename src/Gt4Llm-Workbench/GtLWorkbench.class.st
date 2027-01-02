"
I am the Agent Workbench: the root object and the API of the work sessions kept under one root folder.

A work session ({{gtClass:GtLWorkSession}}) is one task with its own GT image (its agent image) and its own coding agent. I create work sessions from a request ({{gtMethod:GtLWorkbench>>#newRequest}}, {{gtMethod:GtLWorkbench>>#create:}}), list those my catalog reads from the root ({{gtMethod:GtLWorkbench>>#workSessions}}, {{gtClass:GtLWorkSessionCatalog}}), group them in categories ({{gtMethod:GtLWorkbench>>#categories}}), and run the operations of the whole workbench: Stop all ({{gtClass:GtLStopAll}}; a script calls {{gtMethod:GtLWorkbench>>#stopAllBlocking}}), Delete unused ({{gtMethod:GtLWorkbench>>#deleteUnusedSince:}}) and the change of a setting ({{gtMethod:GtLWorkbench>>#change:to:}}). The operations of one work session are sent to it. The kinds of every operation are in my registry ({{gtClass:GtLOperationRegistry}}). My API answers operations, never remote results, so the UI, scripts and the workbench MCP tools act the same way.

Rules a caller relies on:
- only the workbench image that holds the lease ({{gtClass:GtLWorkbenchLease}}) writes under the root: descriptors, records, settings, categories and Beacon logs; another one on the same root is read-only and says why ({{gtMethod:GtLWorkbench>>#readOnlyReason}});
- my announcer tells open tools what changed ({{gtClass:GtLWorkbenchWorkSessionsChanged}}, its subclass {{gtClass:GtLWorkbenchCategoriesChanged}}, {{gtClass:GtLWorkbenchSettingsChanged}});
- the outside world is my system ({{gtClass:GtLWorkbenchSystem}}), whose parts an example replaces by fakes.

My other parts: the layout of the root ({{gtClass:GtLWorkbenchLayout}}), the profiles new requests start from ({{gtClass:GtLWorkbenchProfile}}), the settings ({{gtClass:GtLWorkbenchSettings}}) and their file ({{gtClass:GtLWorkbenchSettingsFile}}), what my tools remember between their openings ({{gtClass:GtLWorkbenchUiMemory}}), the port allocator ({{gtClass:GtLPortAllocator}}), the monitor ({{gtClass:GtLWorkbenchMonitor}}), the environment an agent gets ({{gtClass:GtLAgentEnvironmentResolution}}) and my Beacon log ({{gtClass:GtLWorkbenchBeaconLog}}).

Scripts take the image's own workbench from {{gtMethod:GtLWorkbenchActivation class>>#workbench}}, which says why when there is none. A script or an example builds another workbench on a root of its own with {{gtMethod:GtLWorkbench class>>#root:system:}} and activates it with {{gtMethod:GtLWorkbenchActivation class>>#activate:}}.
"
Class {
	#name : 'GtLWorkbench',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'profiles',
		'catalog',
		'system',
		'portAllocator',
		'settings',
		'monitor',
		'announcer',
		'palette',
		'lease',
		'operationEnvironment',
		'registry',
		'workbenchMcpToolsService',
		'builtInProfiles',
		'lepiterDatabase',
		'terminalApplication',
		'categoriesMutex',
		'continuableConversations',
		'beaconLog',
		'settingsFile',
		'uiMemory'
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

{ #category : 'admission' }
GtLWorkbench class >> deletedWorkSessionRuleName [
	^ 'deleted work session'
]

{ #category : 'operations' }
GtLWorkbench class >> imageRunningLimitName [
	^ 'images'
]

{ #category : 'admission' }
GtLWorkbench class >> kindStateRuleName [
	^ 'kind state'
]

{ #category : 'quit policy' }
GtLWorkbench class >> kindsOfTheQuitPolicy [
	"What a workbench being disabled still admits: Stop all and the shutdowns it runs."

	^ #(#shutdown #stopAll)
]

{ #category : 'instance creation' }
GtLWorkbench class >> layout: aLayout system: aSystem [
	^ self new setLayout: aLayout system: aSystem
]

{ #category : 'admission' }
GtLWorkbench class >> leaseAndDeactivationRuleName [
	^ 'lease file and deactivation'
]

{ #category : 'menu' }
GtLWorkbench class >> menuGroupNamed: aSymbol [
	"The groups of the workbench's Actions menu in their order: the sessions, the workbench agent, inspection and removal."

	| anIndex |
	anIndex := #(#Sessions #'Workbench agent' #Inspection #Removal) indexOf: aSymbol.
	^ BrMenuItemGroupConfiguration new
		name: aSymbol;
		priority: anIndex * 10
]

{ #category : 'private' }
GtLWorkbench class >> newDefault [
	"A new workbench on the layout the image's enablement decides (GtLWorkbenchRootChoice>>#layout), as the image's own workbench is made."

	^ self
		layout: GtLWorkbenchActivation enablement workbenchLayout
		system: GtLWorkbenchSystem new
]

{ #category : 'accessing' }
GtLWorkbench class >> notMeasuredText [
	"What the Resources view shows for a work session the monitor did not measure yet."

	^ '–'
]

{ #category : 'instance creation' }
GtLWorkbench class >> root: aDirectory system: aSystem [
	^ self layout: (GtLWorkbenchLayout root: aDirectory) system: aSystem
]

{ #category : 'private' }
GtLWorkbench class >> useAsDefault: aWorkbench [
	"Only the enablement, when the image's workbench moves to another root or a failed switch forgets the one it made (GtLWorkbenchEnablement>>#replaceWorkbenchBy:, #forgetTheWorkbench)."

	Default := aWorkbench
]

{ #category : 'actions' }
GtLWorkbench >> activate [
	"The entry points (Start card, workbench MCP tools, workbench MCP tools service, image startup) activate the workbench through GtLWorkbenchActivation>>activatedWorkbench: the lease, the trash sweep, the folders a cut Create left in creating, a descriptor scan, the sweep of agent environment files left by ended runs, then the monitor, which probes and reconnects in the background (never in a UI or MCP request process), and the workbench MCP tools service of the settings. One workbench image per root: while another live workbench image holds the lease, or while I am deactivated, nothing is activated and the reason is in the monitor's errors, which the Workbench tool shows. In a root another workbench version wrote (rootProblem) I activate too, so that Stop, Kill, Delete and the quit policy still run there. Answers self; again is harmless."

	monitor isRunning ifTrue: [ ^ self ].
	self lease acquire ifFalse: [ ^ self noteActivationRefused ].
	self sweepTrash do: [ :each | monitor noteError: each ].
	self sweepCreatingFolders do: [ :each | monitor noteError: each ].
	catalog scan.
	self sweepAgentEnvironmentFiles do: [ :each | monitor noteError: each ].
	monitor start.
	(self mayWrite and: [ settings workbenchMcpToolsPort notNil ])
		ifTrue: [ [ self workbenchMcpToolsService restore ]
				on: Error
				do: [ :anError | 
					monitor
						noteError: 'workbench MCP tools service not restored: ' , anError messageText asString ] ].
	self announcer announce: (GtLWorkbenchActivated workbench: self)
]

{ #category : 'accessing' }
GtLWorkbench >> activityNumberAt: aKey of: aWorkSession [
	"A number of the current conversation's activity snapshot, which the descriptor keeps across workbench image restarts; nil before there is one."

	^ (self activitySnapshotOf: aWorkSession)
		ifNotNil: [ :aSnapshot | aSnapshot at: aKey ifAbsent: [ nil ] ]
]

{ #category : 'private' }
GtLWorkbench >> activitySnapshotOf: aWorkSession [
	^ aWorkSession agent currentConversation
		ifNotNil: [ :aConversation | aConversation activitySnapshot ]
]

{ #category : 'categories' }
GtLWorkbench >> addCategory: aName [
	^ self changeCategories: [ :theCategories | theCategories add: aName ]
]

{ #category : 'profiles' }
GtLWorkbench >> addProfile: aProfile [
	profiles addFirst: aProfile.
	^ aProfile
]

{ #category : 'workbench MCP tools' }
GtLWorkbench >> addWorkbenchMcpToolsTo: aMcpServer [
	"Uses only tools and addTools:, which release v1.1.721 has too; it lacks GtLMcpServer>>addToolsUnlessServed:. Adding again adds no duplicates."

	| theServedNames |
	theServedNames := (aMcpServer tools collect: [ :each | each name ]) asSet.
	aMcpServer
		addTools: ((GtLWorkbenchMcpTool allFor: self)
				reject: [ :each | theServedNames includes: each name ]) asArray
]

{ #category : 'admitting' }
GtLWorkbench >> admissionRefusalReasonFor: anOperation [
	"Read at every admission, from the lease file itself. While I am being deactivated, only the operations of my quit policy are admitted (kindsOfTheQuitPolicy). The typed actions name the host intent they need (GtLAction>>#hostIntent), so a plan the host cannot run is refused already when it is made (GtLPlan>>#add:)."

	(self deactivationRefusalOf: anOperation kindKey)
		ifNotNil: [ :aReason | ^ aReason ].
	^ self lease refusalReasonAtAdmission
]

{ #category : 'operations' }
GtLWorkbench >> admissionRules [
	"My rules of the runner's admission (GtLOperationAdmission>>#addRules:ofClient:), asked after the core's busy rule and before its plan refusal, for an operation of a work session only; an operation on the workbench target is judged by its planner instead (GtLWorkbenchPlanner>>#refusalOf:from:)."

	^ {GtLAdmissionRule
			named: self class deletedWorkSessionRuleName
			phase: #unlocked
			question: 'For an operation of a work session: is the work session being deleted?'
			check: [ :anAttempt | 
				anAttempt operation workSession isBeingDeleted
					ifTrue: [ anAttempt operation workSession deletedReason ] ].
		GtLAdmissionRule
			named: self class leaseAndDeactivationRuleName
			phase: #unlocked
			question: 'For an operation of a work session: does this workbench image hold the lease, as the lease file says now, and is it not being deactivated (at a quit only the quit policy''s operations run then)?'
			check: [ :anAttempt | self admissionRefusalReasonFor: anAttempt operation ].
		GtLAdmissionRule
			named: self class kindStateRuleName
			phase: #unlocked
			question: 'For an operation of a work session: do the state and the conditions of the work session allow the operation''s kind?'
			check: [ :anAttempt | anAttempt operation kindStateRefusalIn: anAttempt operation workSession status ]}
		do: [ :each | 
			each
				judgingOnly: [ :anOperation | anOperation workSession notNil ]
				as: 'an operation of a work session' ]
]

{ #category : 'agent' }
GtLWorkbench >> agentEnvironmentEntriesFor: aSpec [
	"Every variable an agent of aSpec gets or is denied, with where it comes from (GtLAgentEnvironmentResolution)."

	^ (self agentEnvironmentOf: aSpec) entries
]

{ #category : 'agent' }
GtLWorkbench >> agentEnvironmentOf: aSpec [
	"How the environment of an agent of aSpec is resolved: from the workbench image's environment and the agent home."

	^ GtLAgentEnvironmentResolution
		spec: aSpec
		inherited: system inheritedEnvironment
		agentHome: self agentHome
]

{ #category : 'accessing' }
GtLWorkbench >> agentFolderAt: aPath [
	"The agent folder of a work session of mine."

	^ GtLAgentFolder directory: (layout fileAt: aPath)
]

{ #category : 'accessing' }
GtLWorkbench >> agentFoldersInUseBy: anAgentKindOrNil [
	"Each agent folder outside the session folders that a work session with an agent of anAgentKindOrNil's kind uses -> those work sessions, in the order of their names: what the New session form offers to share, since a folder holds one agent."

	| theFolders |
	anAgentKindOrNil ifNil: [ ^ #() ].
	theFolders := OrderedDictionary new.
	(self workSessions
		select: [ :each | 
			each spec agentKind notNil
				and: [ each spec agentKind class = anAgentKindOrNil class
						and: [ each agentFolder notNil
								and: [ each directory isNil
										or: [ (each directory contains: each agentFolder directory) not ] ] ] ] ])
		do: [ :each | 
			(theFolders
				at: each agentFolder directory
				ifAbsentPut: [ OrderedCollection new ]) add: each ].
	^ (theFolders associations
		collect: [ :each | 
			each key
				-> (each value asSortedCollection: [ :a :b | a name <= b name ]) asArray ])
		asSortedCollection: [ :a :b | a key fullName <= b key fullName ]
]

{ #category : 'accessing' }
GtLWorkbench >> agentHome [
	"The HOME of the agents this workbench starts: the agentHome setting, else the account's home."

	^ settings agentHome
		ifNil: [ system agentHome ]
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
		ifNil: [ system agentHome ]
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
GtLWorkbench >> announceWorkSessionsChanged [
	self announcer
		announce: (GtLWorkbenchWorkSessionsChanged new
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

{ #category : 'beacon' }
GtLWorkbench >> beaconLog [
	"My Beacon log: its emitter, its files under my root and their readers (GtLWorkbenchBeaconLog)."

	^ beaconLog ifNil: [ beaconLog := GtLWorkbenchBeaconLog workbench: self ]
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
	"Made again only when a <gtLWorkbenchProfile: n> method is added, removed or changed, so that a profile stays the same object while a form or a request holds it. A new GT release changes no profile: their release source follows a rule (GtLReleaseChoice)."

	| theSelectors theKey |
	theSelectors := GtLWorkbenchProfile builtInSelectors.
	theKey := theSelectors
			collect: [ :each | GtLWorkbenchProfile class lookupSelector: each ].
	(builtInProfiles notNil and: [ builtInProfiles key = theKey ])
		ifFalse: [ builtInProfiles := theKey
					-> (theSelectors collect: [ :each | GtLWorkbenchProfile perform: each ]) ].
	^ builtInProfiles value
]

{ #category : 'accessing' }
GtLWorkbench >> catalog [
	^ catalog
]

{ #category : 'categories' }
GtLWorkbench >> categories [
	"Read at each use: the file is the truth, and only the lease holder writes it. While this workbench image may not write it, the folds shown are the ones it keeps in memory; once it may write, they are forgotten and the file's are shown."

	| theCategories |
	theCategories := GtLWorkSessionCategories onFile: self layout categoriesFile.
	(self refusalToChange: theCategories)
		ifNil: [ self uiMemory folds: nil ]
		ifNotNil: [ :aReason | theCategories foldsInMemory: self uiMemory folds ].
	^ theCategories
]

{ #category : 'categories' }
GtLWorkbench >> categoriesMutex [
	^ categoriesMutex
]

{ #category : 'categories' }
GtLWorkbench >> categoriesNoteOf: theCategories [
	"What the Sessions list says above its categories while they cannot change: a problem of the categories file whole; for a workbench that changes nothing (a root another version wrote, read-only, disabled) only its first clause, since the note under the header of the Workbench tool and the Start card says why."

	| aRefusal |
	aRefusal := self refusalToChange: theCategories.
	aRefusal ifNil: [ ^ nil ].
	^ (self rootProblem notNil or: [ self mayWrite not ])
		ifTrue: [ 'categories cannot change: ' , (self menuReasonOf: aRefusal) ]
		ifFalse: [ aRefusal ]
]

{ #category : 'settings' }
GtLWorkbench >> change: aSetting to: aString [
	"A change of a setting is an operation on the workbench target (GtLChangeSettingPlanner); if it is interrupted, its undo sets the old value again. Answers the operation at once: submitted, refused by the admission (only the lease holder runs it), or, when its planner refused it as it was made (a malformed value, a root another workbench version wrote), refused before its submit by the rule plan refusal, with nothing journaled. The UI calls me and shows the end with whenEnded: (the Settings view shows that it applies, then its outcome, GtLOperation>>#reasonUnlessDone); a script that needs the outcome asks changeSettingAt:to:. The Settings view updates on a change: a setup type offered or no longer offered brings or hides its settings."

	| aPlan anOperation |
	aPlan := self
			workbenchPlanOf: #changeSetting
			for: (Dictionary new
					at: 'setting' put: aSetting key asString;
					at: 'text' put: aString;
					yourself).
	aPlan refusal ifNil: [ ^ self submitWorkbenchPlan: aPlan ].
	anOperation := (self operationEnvironment workbenchTarget
			newOperationFor: aPlan)
			requestedBy: GtLOperationRequester value;
			yourself.
	anOperation
		endRefused: aPlan refusal
		by: (anOperation admissionRuleNamed: GtLOperationAdmission planRefusalRuleName)
		journaled: false.
	^ anOperation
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
	"For a script: the setting of that key changes as the Settings view changes it (change:to:), and I answer its outcome: nil when it is done, else why it was refused or failed. In a process of its own I wait for its end, at most the Stop all timeout. Where no wait is allowed (the UI process, as a Lepiter snippet's Play runs it) I do not wait: I answer the outcome when the change ended already, else which change runs and where its end shows. change:to: answers the operation instead."

	| anOperation |
	anOperation := self
			change: ((GtLWorkbenchSettings named: aSettingKey ifNone: [ nil ])
					ifNil: [ ^ 'no setting named ' , aSettingKey printString ])
			to: aString.
	anOperation isEndSettled ifTrue: [ ^ anOperation reasonUnlessDone ].
	anOperation reasonNotToWait
		ifNotNil: [ ^ anOperation label , ' to ' , aString printString , ': '
				, anOperation summary
				, '; it is not waited for here: its end shows in the Operations view of the workbench, or in a block given to whenEnded: of the operation that change:to: answers' ].
	[ anOperation waitWithin: settings stopAllTimeout ]
		on: GtLWaitTimedOut
		do: [ :anError | anError return: nil ].
	^ anOperation reasonUnlessDone
]

{ #category : 'operations' }
GtLWorkbench >> checkImageStartAllowed [
	"A deactivated workbench starts no image, also for an operation admitted before (GtLWorkSessionImageController>>#start:)."

	self deactivationReason
		ifNotNil: [ :aReason | self error: 'no image is started: ' , aReason ]
]

{ #category : 'operations' }
GtLWorkbench >> childOperationsOf: anOperation [
	"The child operations anOperation's steps ran (their outputs childOperation and childOperations), as the runner knows them; a child refused before its admission is only in its step's outputs."

	| theIds |
	theIds := OrderedCollection new.
	(1 to: anOperation plan steps size)
		do: [ :anIndex | 
			| theOutputs |
			theOutputs := anOperation outputsOfStep: anIndex.
			(theOutputs at: 'childOperation' ifAbsent: [ nil ])
				ifNotNil: [ :anId | theIds add: anId ].
			theIds addAll: (theOutputs at: 'childOperations' ifAbsent: [ #() ]) ].
	^ (theIds
		collect: [ :each | self operationEnvironment runner operationAt: each ]
		thenReject: [ :each | each isNil ]) asArray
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
	^ 'Work sessions (' , self workSessions size printString , ')'
		, (self stateCountsText ifNotEmpty: [ :aText | ' · ' , aText ])
]

{ #category : 'api' }
GtLWorkbench >> create: aRequest [
	^ self create: aRequest previewed: aRequest preview
]

{ #category : 'private' }
GtLWorkbench >> create: aRequest previewed: aCreateOperation [
	"Submits the operation whose steps were shown (its builder already ran), asked by whoever submits it now. An operation submitted before is refused by a record of its own and stays as it is. A root written by another workbench version (rootProblem), a plan the host refuses (a step whose intent it has not built), a request with problems or a name taken since the plan was made is refused before the catalogue holds its work session, by the admission's rule plan refusal: a refused Create adds no row. The name is checked and the row added under one lock, so two Creates never hold one name."

	| theSubmissions theProblems aRule aWorkSession aTaken |
	aCreateOperation isRefused ifTrue: [ ^ aCreateOperation ].
	aWorkSession := aCreateOperation workSession.
	theSubmissions := aWorkSession submissions.
	(theSubmissions isNew: aCreateOperation)
		ifFalse: [ ^ theSubmissions submit: aCreateOperation confirmed: nil ].
	aRule := aCreateOperation
			admissionRuleNamed: GtLOperationAdmission planRefusalRuleName.
	self rootProblem
		ifNotNil: [ :aReason | 
			aCreateOperation
				endRefused: aReason
				by: aRule
				journaled: false.
			^ aCreateOperation ].
	aCreateOperation plan refusal
		ifNotNil: [ :aReason | 
			aCreateOperation
				endRefused: aReason
				by: aRule
				journaled: false.
			^ aCreateOperation ].
	theProblems := aRequest validate.
	theProblems
		ifNotEmpty: [ aCreateOperation
				endRefused: ('; ' join: (theProblems collect: [ :each | each text ]))
				by: aRule
				journaled: false.
			^ aCreateOperation ].
	aCreateOperation requestedBy: GtLOperationRequester value.
	operationEnvironment runner
		critical: #sessionName
		during: [ (aTaken := self isSessionNameTaken: aWorkSession name)
				ifFalse: [ catalog add: aWorkSession ] ].
	aTaken
		ifTrue: [ aCreateOperation
				endRefused: 'the name ' , aWorkSession name
						, ' was taken since the plan was made: show the plan again'
				by: aRule
				journaled: false.
			^ aCreateOperation ].
	self ensureRootForTheWorkbenchJournal.
	^ theSubmissions submit: aCreateOperation confirmed: nil
]

{ #category : 'accessing' }
GtLWorkbench >> createRefusal [
	"Why New session, Continue a conversation and Create are refused now, or nil: the root's problem first (rootProblem), then why this workbench image writes nothing (readOnlyRefusal)."

	^ self rootProblem ifNil: [ self readOnlyRefusal ]
]

{ #category : 'activation' }
GtLWorkbench >> deactivateBecause: aReason [
	"Until the activation lifts it, the submissions admit nothing, no image spawns, the monitor does not run and I do not activate: an open tool or an operation that was running cannot act for a disabled workbench. The open tools show aReason."

	[ monitor stop ] ensure: [ self lease withdrawBecause: aReason ].
	self announcer announce: (GtLWorkbenchDeactivated workbench: self)
]

{ #category : 'activation' }
GtLWorkbench >> deactivatingReason [
	self lease isBeingWithdrawn ifFalse: [ ^ nil ].
	^ 'the workbench is being disabled in this image: only the Shut downs of its quit policy are admitted'
]

{ #category : 'activation' }
GtLWorkbench >> deactivationReason [
	^ self lease withdrawalReason ifNil: [ self deactivatingReason ]
]

{ #category : 'operations' }
GtLWorkbench >> deactivationRefusalOf: aKindKey [
	(self lease isBeingWithdrawn
		and: [ (self class kindsOfTheQuitPolicy includes: aKindKey) not ])
		ifTrue: [ ^ self deactivatingReason ].
	^ nil
]

{ #category : 'claude' }
GtLWorkbench >> defaultClaudeFolder [
	"The Claude folder a new request for Claude Code and the workbench agent start from (the setting claudeFolder): nil for Claude's default."

	^ GtLClaudeFolder storedPathOf: settings claudeFolder home: self agentHome
]

{ #category : 'accessing' }
GtLWorkbench >> defaultSharedAgentFolderPolicy [
	"The agent folder policy of a new request from the setting Default shared agent folder: nil when it is empty, a shared folder for a name, an existing folder for an absolute path, stored by its real path (GtLWorkbenchLayout>>#realPathOf:)."

	| aText |
	aText := (settings defaultSharedAgentFolder ifNil: [ '' ]) trimBoth.
	aText isEmpty ifTrue: [ ^ nil ].
	^ (system host isAbsolutePath: aText)
		ifTrue: [ GtLExistingAgentFolderPolicy path: (self layout realPathOf: aText) ]
		ifFalse: [ GtLSharedAgentFolderPolicy named: aText ]
]

{ #category : 'operations' }
GtLWorkbench >> deleteUnusedPlanOf: theWorkSessions since: aDateAndTimeOrNil [
	| aRequest |
	aRequest := Dictionary new
			at: 'workSessions'
				put: (theWorkSessions collect: [ :each | each id ]) asArray;
			yourself.
	aDateAndTimeOrNil
		ifNotNil: [ aRequest at: 'unusedSince' put: aDateAndTimeOrNil asString ].
	^ self workbenchPlanOf: #deleteUnused for: aRequest
]

{ #category : 'api' }
GtLWorkbench >> deleteUnusedSince: aDateAndTime [
	"Delete unused: one operation on the workbench target whose steps run a Delete of each work session unusedSince: aDateAndTime as its children (GtLDeleteUnusedPlanner). Each child step checks again that its work session was not used since aDateAndTime, and a child that would lose work is refused with what it would lose; the others go on. Answers the operation; its children are childOperationsOf:."

	^ self
		submitWorkbenchPlan: (self deleteUnusedPlanOf: (self unusedSince: aDateAndTime) since: aDateAndTime)
]

{ #category : 'activation' }
GtLWorkbench >> endedRunOfEnvironmentFile: aFile [
	"Files are named <work session>-<launch id>.env."

	self workSessions
		do: [ :aWorkSession | 
			| aPrefix |
			aPrefix := aWorkSession name , '-'.
			(aFile basename beginsWith: aPrefix)
				ifTrue: [ (aWorkSession agent
						runWithLaunchId: (aFile basenameWithoutExtension allButFirst: aPrefix size))
						ifNotNil: [ :aRun | (aRun hasEnded or: [ aRun isPending ]) ifTrue: [ ^ aRun ] ] ] ].
	^ nil
]

{ #category : 'operations' }
GtLWorkbench >> ensureRootForTheWorkbenchJournal [
	"Create journals in the workbench journal, the root's journal.jsonl, before its folder step makes the root's first folders: a journal never creates its folder, so the lease holder makes the root here. A root it cannot make leaves the Create refused by its journal."

	self mayWrite ifFalse: [ ^ self ].
	[ system host ensureFolder: layout root ]
		on: Error
		do: [ :anError | anError return: nil ]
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
	"Folds or unfolds a category of the Sessions list; every list of this workbench follows. Only the lease holder writes the fold into categories.json: another workbench image, or one that cannot read the file, folds in memory, from the folds it shows, and answers why."

	| aReason theFolds |
	aReason := self
			changeCategories: [ :theCategories | theCategories fold: aName collapsed: aBoolean ].
	aReason ifNil: [ ^ nil ].
	theFolds := self categories collapsedNames asSet.
	aBoolean
		ifTrue: [ theFolds add: aName ]
		ifFalse: [ theFolds remove: aName ifAbsent: [ nil ] ].
	self uiMemory folds: theFolds.
	self announceCategoriesChanged.
	^ aReason
]

{ #category : 'accessing' }
GtLWorkbench >> forgetNewSessionDraft: aRequest [
	self uiMemory forgetNewSessionDraft: aRequest
]

{ #category : 'reading' }
GtLWorkbench >> forgetWhatWasReadFromDisk [
	"A deactivated workbench holds nothing that is not on disk, and another workbench image may have changed it meanwhile: the work sessions, their conversations and journals, the settings and the lists of conversations to continue are read again, the rows by the next scan, and the monitor probes them at its next tick. The open tools keep me, and the scan announces the new rows."

	settings := self readSettings.
	catalog := GtLWorkSessionCatalog workbench: self.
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

{ #category : 'views' }
GtLWorkbench >> gtActionsDropdownFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Actions';
		tooltip: 'Workbench actions: new session, stop all, delete the unused work sessions';
		icon: BrGlamorousVectorIcons hamburger;
		id: #'workbench-actions';
		priority: 5;
		menuItemsForObject: self fromTarget: GtLWorkbenchActionTarget
]

{ #category : 'views' }
GtLWorkbench >> gtBeaconLogFor: aView [
	<gtView>
	^ aView forward
		title: 'Log';
		priority: 72;
		object: [ self beaconLog ];
		view: #gtLogFor:
]

{ #category : 'views' }
GtLWorkbench >> gtContinueConversationActionFor: anAction [
	<gtAction>
	^ anAction dropdown
		target: GtLWorkbenchActionTarget;
		label: 'Continue in a new work session…';
		id: #'workbench-continue-conversation';
		priority: 11;
		menuItemGroup: (self class menuGroupNamed: #Sessions);
		menuDisable: [ self createRefusal notNil
				or: [ self newSessionDraft continuableConversations isNil ] ];
		menuItemPreview: [ self createRefusal
				ifNotNil: [ self menuReadOnlyText ]
				ifNil: [ self newSessionDraft continuableConversations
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
		label: (self registry kindAt: #deleteUnused) label , '…';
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
		question: 'Which files does the workbench version, at which version, and what happens to a file a newer workbench wrote?';
		items: [ GtLFileFormat declaredFormats ];
		column: 'File' text: [ :each | each name ];
		column: 'Kind'
			text: [ :each | each kind ]
			width: 70;
		column: 'Version'
			text: [ :each | each version printString ]
			width: 60;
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
		updateWhen: GtLWorkbenchWorkSessionsChanged , GtLWorkSessionChanged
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
				'Workbench agent folder' -> self workbenchAgentFolder} ];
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
GtLWorkbench >> gtLogInWorkbenchAgentActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Log in Claude Code for the workbench agent';
		id: #'workbench-log-in-workbench-agent';
		priority: 52;
		menuItemGroup: (self class menuGroupNamed: #'Workbench agent');
		menuDisable: [ self workbenchAgentLoginRefusal notNil ];
		menuItemPreview: [ self workbenchAgentLoginRefusal
				ifNil: [ 'Terminal with /login into the Claude folder '
						, self workbenchAgent claudeLogin folderName ]
				ifNotNil: [ :aReason | self menuReasonOf: aReason ] ];
		action: [ self workbenchAgent claudeLogin ifNotNil: [ :aLogin | aLogin open ] ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtMemoryFoldersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Memories';
		priority: 85;
		question: 'Which shared memory folders do the Claude Code agents of the work sessions use, and which work sessions use each?';
		items: [ self memoryFolders ];
		column: 'Memory folder'
			text: [ :each | each name ]
			width: 220;
		column: 'Files'
			text: [ :each | each filesText ]
			width: 160;
		column: 'Used by' text: [ :each | each usersText ];
		send: [ :each | each ]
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
		menuDisable: [ self createRefusal notNil ];
		menuItemPreview: [ self createRefusal ifNil: [ '' ] ifNotNil: [ self menuReadOnlyText ] ];
		content: [ :anActionElement :aTargetElement :anExplicitMenu | 
			GtLWorkSessionRequestElement
				dropdownOn: self newSessionDraft
				menu: anExplicitMenu ]
]

{ #category : 'actions' }
GtLWorkbench >> gtOpenWorkbenchAgentActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Open the workbench agent';
		id: #'workbench-open-workbench-agent';
		priority: 51;
		menuItemGroup: (self class menuGroupNamed: #'Workbench agent');
		menuDisable: [ self workbenchAgent refusalReason notNil ];
		menuItemPreview: [ self menuReasonOf: self workbenchAgent refusalReason ];
		action: [ self workbenchAgent open ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtOperationsFor: aView [
	<gtView>
	| aList |
	aList := aView columnedList
			title: 'Operations';
			priority: 66;
			question: 'Which operations ran on the work sessions of this workbench, also before the workbench image restarted: on which work session, when, who asked, how did each end, and which repaired which? An operation that did not end done offers its repairs in its menu and as its actions.';
			items: [ self operationsOfWorkSessions asArray ];
			column: 'Started'
				text: [ :each | 
					each startedAt
						ifNil: [ '' ]
						ifNotNil: [ :aTime | aTime asLocal printString first: 19 ] ]
				width: 150;
			column: 'Work session'
				text: [ :each | each workSession title ]
				width: 160;
			column: 'Operation'
				text: [ :each | each label ]
				width: 190;
			column: 'State'
				text: [ :each | each state ]
				width: 80;
			column: 'Asked by'
				text: [ :each | each requestedBy ]
				width: 115;
			column: 'Summary' text: [ :each | each rowSummary ];
			updateWhen: GtLWorkbenchWorkSessionsChanged , GtLWorkSessionChanged
				in: [ self announcer ].
	^ GtLWorkSessionOperation addRepairItemsTo: aList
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
		question: 'What happens to the running work sessions when this workbench image quits?';
		items: [ settings quitPolicyToggles ];
		column: 'Setting' text: [ :each | each key ];
		column: 'On'
			stencil: [ :each | 
				GtLQuitPolicyToggleElement new
					setSetting: (GtLWorkbenchSettings named: each value ifNone: [ nil ])
					workbench: self ]
			width: 360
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
		title: 'Resume lines';
		priority: 18;
		question: 'For every conversation of every work session: what is it about, and which command line continues it in a terminal?';
		updateWhen: GtLWorkbenchWorkSessionsChanged , GtLWorkSessionChanged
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
GtLWorkbench >> gtServeWorkbenchMcpToolsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Serve workbench MCP tools on port ' , self workbenchMcpToolsService proposedPort printString;
		id: #'workbench-serve-workbench-tools';
		priority: 50;
		menuItemGroup: (self class menuGroupNamed: #'Workbench agent');
		menuDisable: [ self isReadOnly or: [ self workbenchMcpToolsService isRunning ] ];
		menuItemPreview: [ self workbenchMcpToolsService isRunning
				ifTrue: [ 'serving on port ' , self workbenchMcpToolsService port printString ]
				ifFalse: [ self isReadOnly ifTrue: [ 'read-only' ] ifFalse: [ '' ] ] ];
		action: [ self workbenchMcpToolsService startOnPort: self workbenchMcpToolsService proposedPort ]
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
		label: (self registry kindAt: #stopAll) label , '…';
		id: #'workbench-stop-all';
		priority: 20;
		menuItemGroup: (self class menuGroupNamed: #Sessions);
		menuDisable: [ self stopAllRefusal notNil ];
		menuItemPreview: [ self stopAllRefusal ifNil: [ '' ] ];
		action: [ :anElement | anElement phlow spawnObject: (GtLStopAll workbench: self) ]
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtTypedRecordTypesFor: aView [
	<gtView>
	^ aView forward
		title: 'Record types';
		priority: 81;
		question: 'Which name does each persisted strategy have in the files, and which older names does it still read?';
		object: [ GtLRecordTypes new
				builtInPackageNames: GtLWorkbenchPackages packageNames;
				yourself ];
		view: #gtTypesFor:
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtWorkSessionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Table';
		priority: 15;
		question: 'Which work sessions exist, in which state, what does each agent do now, how much context and how many output tokens has it used, and which work sessions are older than the workbench image?';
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
			stencil: [ :each | GtLStatusBadgeElement new status: each statusBadge ]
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
		updateWhen: GtLWorkbenchWorkSessionsChanged , GtLWorkSessionChanged
			in: [ self announcer ]
]

{ #category : 'operations' }
GtLWorkbench >> hasOperationEnvironment [
	"Whether my operations' environment was made: asking for it makes it."

	^ operationEnvironment notNil
]

{ #category : 'accessing' }
GtLWorkbench >> imageRunningLimit [
	"The running images of my work sessions and the admitted operations that start one, against the settings' maxRunningImages: an operation that starts an image takes a place at admission, in the runner's mutex, and gives it back at its end."

	^ self operationEnvironment runningLimitAt: self class imageRunningLimitName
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

{ #category : 'background' }
GtLWorkbench >> inBackground: aBlock named: aString noting: aPrefix then: aThenBlock [
	"Background work of this workbench as a GT promise of my environment's scheduler (GtLOperationScheduler>>#promiseOf:named:), in a process named aString: in a process of its own in the workbench image, at once in the examples. aThenBlock gets aBlock's value, in the same process, once that promise is fulfilled; an error of either is one of my monitor's errors (aPrefix, then the error's description), never lost, and an error of aBlock skips aThenBlock. Answers the promise of aBlock's value: pending while it runs."

	| aPromise |
	aPromise := self system scheduler promiseOf: aBlock named: aString.
	(aPromise then: aThenBlock)
		then: [ :aValue | aValue ]
		otherwise: [ :anError | 
			self monitor noteError: aPrefix , anError description.
			nil ].
	^ aPromise
]

{ #category : 'testing' }
GtLWorkbench >> isActive [
	"Whether a workbench image activated me: my monitor runs or I hold the lease."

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

{ #category : 'operations' }
GtLWorkbench >> isMakingTheFolderOf: aName [
	^ self workSessions
		anySatisfy: [ :each | 
			each name = aName
				and: [ each operations
						anySatisfy: [ :anOperation | 
							anOperation kindKey = #create
								and: [ #(#pending #running) includes: anOperation state ] ] ] ]
]

{ #category : 'testing' }
GtLWorkbench >> isReadOnly [
	^ self mayWrite not
]

{ #category : 'work sessions' }
GtLWorkbench >> isSessionNameTaken: aName [
	"Whether a new work session may not take aName: a session folder of that name exists, one is being made (creating/<name>), or a work session of mine has it (its Create may not have made its folder yet)."

	^ (layout sessionsDirectory / aName) exists
		or: [ (layout creatingDirectory / aName) exists
				or: [ self workSessions anySatisfy: [ :each | each name = aName ] ] ]
]

{ #category : 'journal' }
GtLWorkbench >> journal [
	"The workbench target's journal, journal.jsonl in my root: Create and Delete of the work sessions, and the lease taken."

	^ self operationEnvironment workbenchTarget journal
]

{ #category : 'accessing' }
GtLWorkbench >> journalLines [
	"Every line of the work sessions' journals and of the workbench target's journal, each with the name of its work session (a deleted one keeps the name its plan journaled), newest first. Lines of the same time keep their order in the file, the last first."

	^ self journalLinesWith: self journal read
]

{ #category : 'journal' }
GtLWorkbench >> journalLinesWith: aReading [
	"As journalLines, with a reading of the workbench target's journal. Its lines come before those of the work sessions' journals among lines of the same time: Create runs before a work session's journal begins."

	| theLines theNames |
	theLines := OrderedCollection new.
	theNames := self workSessionNamesIn: aReading.
	aReading lines
		do: [ :each | theLines add: (theNames at: (each at: 'operation' ifAbsent: [ nil ]) ifAbsent: [ 'workbench' ]) -> each ].
	self workSessions
		do: [ :aWorkSession | aWorkSession journal lines do: [ :each | theLines add: aWorkSession name -> each ] ].
	^ theLines reversed asArray
		sort: [ :a :b | (self timeOfJournalLine: a value) >= (self timeOfJournalLine: b value) ]
]

{ #category : 'journal' }
GtLWorkbench >> journalOn: aFile [
	"A journal of my root (the workbench target's, or a work session's): only the lease holder writes it, and its operations read back as the workbench's."

	^ (GtLJournal file: aFile)
		writePolicy: [ self journalWriteRefusal ];
		operationReader: [ :theEvents :anId | GtLWorkSessionOperation readBack: theEvents id: anId ];
		otherEvents: GtLWorkSessionStateLines events;
		yourself
]

{ #category : 'accessing' }
GtLWorkbench >> journalRows [
	"The rows of the Journal view: the problems of one read of the workbench target's journal and of the lines this image could not write there first, then the journalLines, each with the plan of its operation."

	| aReading theLines thePlans |
	aReading := self journal read.
	theLines := self journalLinesWith: aReading.
	thePlans := GtLWorkbenchJournalLineRow plansIn: (theLines collect: [ :each | each value ]).
	^ ((aReading problems , self journal writeProblems)
		collect: [ :each | GtLWorkbenchJournalProblemRow journal: self journal text: each ])
		, (theLines
				collect: [ :each | 
					GtLWorkbenchJournalLineRow
						workSessionName: each key
						line: each value
						plan: (thePlans at: (each value at: 'operation' ifAbsent: [ nil ]) ifAbsent: [ nil ]) ])
]

{ #category : 'journal' }
GtLWorkbench >> journalWriteRefusal [
	"The write policy of my journals: the lease (lease.lock is read on every line)."

	^ self mayWrite
		ifTrue: [ nil ]
		ifFalse: [ (self readOnlyRefusal ifNil: [ 'another workbench image holds the lease' ]) asString ]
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

{ #category : 'lease' }
GtLWorkbench >> leaseReading [
	"The lease as the operations read it: this image holds it while it may write (also a workbench that never asked for it, while no live workbench image holds it); else the VM session and the holder id that hold lease.lock, and whether its holder is stale. Reads lease.lock: the monitor notes it in each cycle (noteLease)."

	| aHolder |
	self mayWrite
		ifTrue: [ ^ GtLLeaseReading
				holder: self operationVmSession
				id: self lease holderId
				stale: false ].
	aHolder := [ self lease currentHolder ]
			on: Error
			do: [ :anError | anError return: nil ].
	aHolder ifNil: [ ^ GtLLeaseReading holder: nil stale: true ].
	^ GtLLeaseReading
		holder: (aHolder at: 'vmSessionId' ifAbsent: [ nil ])
		id: (aHolder at: 'holderId' ifAbsent: [ nil ])
		stale: ([ self lease isStale: aHolder ]
				on: Error
				do: [ :anError | anError return: true ])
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

{ #category : 'accessing' }
GtLWorkbench >> locationOf: aFile [
	"aFile under my folder as a location of the root workbench, which my operations resolve (GtLWorkbenchOperationEnvironment>>#folderOfRoot:)."

	| aRoot |
	aRoot := layout root fullName.
	aFile fullName = aRoot ifTrue: [ ^ GtLLocation root: 'workbench' path: '' ].
	(aFile fullName beginsWith: aRoot , '/')
		ifFalse: [ ^ self error: aFile fullName , ' is not under the workbench folder ' , aRoot ].
	^ GtLLocation root: 'workbench' path: (aFile fullName allButFirst: aRoot size + 1)
]

{ #category : 'testing' }
GtLWorkbench >> mayWrite [
	"Descriptors, records, measurements, settings and categories are written only by the lease holder. A query: it writes nothing. Whoever writes, a file of a newer format is never written over (GtLJsonFile)."

	^ self lease allowsWriting
]

{ #category : 'accessing' }
GtLWorkbench >> memoryFolders [
	"The shared memory folders: the root's memories/<name> and every other folder a work session's Claude Code memory names, each with its users (GtLMemoryFolder); a folder named through a link is listed once. The workbench never deletes one: the person does, by hand."

	| theDirectories theReal |
	theDirectories := OrderedCollection new.
	theReal := Set new.
	self layout memoriesDirectory isDirectory
		ifTrue: [ (self layout memoriesDirectory directories
				sorted: [ :a :b | a basename <= b basename ])
				do: [ :each | 
					theDirectories add: each.
					theReal add: (self layout realFileOf: each) ] ].
	self workSessions
		do: [ :each | 
			(each spec agentKind ifNotNil: [ :aKind | aKind sharedMemoryPath ])
				ifNotNil: [ :aPath | 
					| aDirectory |
					aDirectory := self layout fileAt: aPath.
					(theReal includes: (self layout realFileOf: aDirectory))
						ifFalse: [ theDirectories add: aDirectory.
							theReal add: (self layout realFileOf: aDirectory) ] ] ].
	^ theDirectories asArray
		collect: [ :each | GtLMemoryFolder directory: each workbench: self ]
]

{ #category : 'accessing' }
GtLWorkbench >> memoryOfNewWorkSessions [
	"The memory (GtLClaudeMemory) Claude Code gets in a new request, from the setting Claude Code memory of new work sessions."

	^ GtLClaudeMemory fromText: settings memoryOfNewWorkSessions in: self layout
]

{ #category : 'actions' }
GtLWorkbench >> menuReadOnlyText [
	"Beside a disabled New session or Continue item (createRefusal): the first clause of the root's problem in a root another workbench version wrote; the whole reason while the workbench is disabled in this image, since it says how to enable it; else 'read-only', whose reason the tool's note gives."

	self rootProblem ifNotNil: [ :aProblem | ^ self menuReasonOf: aProblem ].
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
	"A request of the New session form, from the profile launchWorkSession also starts from without a profile name (quickStartProfile)."

	^ GtLWorkSessionRequest workbench: self profile: self quickStartProfile
]

{ #category : 'accessing' }
GtLWorkbench >> newSessionDraft [
	^ self uiMemory newSessionDraftIfNone: [ self newRequest ]
]

{ #category : 'accessing' }
GtLWorkbench >> newSessionFormExtent [
	^ self uiMemory newSessionFormExtent
]

{ #category : 'accessing' }
GtLWorkbench >> newSessionFormExtent: aPoint [
	self uiMemory newSessionFormExtent: aPoint
]

{ #category : 'activation' }
GtLWorkbench >> notActivatedReason [
	"Why activate left me inactive: I am deactivated, or another live workbench image holds my root's lease (one workbench image per root)."

	^ 'not activated: '
		, (self deactivationReason
				ifNil: [ (self lease readOnlyReason
						ifNil: [ GtLWorkbenchLease anotherWorkbenchImageText ])
						, '; one workbench image per root: quit the other workbench image, or activate again once its lease is stale' ])
]

{ #category : 'activation' }
GtLWorkbench >> noteActivationRefused [
	monitor noteError: self notActivatedReason
]

{ #category : 'lease' }
GtLWorkbench >> noteLease [
	"The monitor's note of the lease, in each cycle: only the lease holder runs operations; another holder noted stops this image's operations at once, without undo, and a holder change makes every target restore again (GtLOperationEnvironment>>#noteLease:)."

	self operationEnvironment noteLease: self leaseReading
]

{ #category : 'lease' }
GtLWorkbench >> noteLeaseTakenFrom: aPreviousHolderOrNil [
	"This image came to hold the lease (GtLWorkbenchLease>>#beTakenFrom:): the operation environment begins a new lease tenure and its targets read their journals again (GtLOperationEnvironment>>#noteLeaseTaken:), and the workbench target's journal gets one leaseTaken line, with the holder and VM session it took the lease from when it took a stale one over."

	| aData |
	self operationEnvironment noteLeaseTaken: self leaseReading.
	aData := OrderedDictionary new
			at: 'holderId' put: self lease holderId;
			at: 'vmSession' put: self operationVmSession;
			at: 'previousHolderId'
				put: (aPreviousHolderOrNil
						ifNotNil: [ :aHolder | aHolder at: 'holderId' ifAbsent: [ nil ] ]);
			at: 'previousVmSession'
				put: (aPreviousHolderOrNil
						ifNotNil: [ :aHolder | aHolder at: 'vmSessionId' ifAbsent: [ nil ] ]);
			yourself.
	[ self journal
		appendOther: 'leaseTaken'
		time: self system now
		data: aData ] on: GtLJournalUnavailable do: [ :anError | anError return: nil ]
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

{ #category : 'accessing' }
GtLWorkbench >> offersFormChoiceClass: aClass [
	"A class that exists only for the examples is offered on the workbenches whose environment names it."

	^ aClass isOfferedOnlyInExamples not
		or: [ system exampleFormChoiceClasses includes: aClass ]
]

{ #category : 'setup types' }
GtLWorkbench >> offersSetupTypeClass: aSetupTypeClass [
	^ (self offeredSetupTypeClassesOf: aSetupTypeClass agentKindClass)
		includes: aSetupTypeClass
]

{ #category : 'operations' }
GtLWorkbench >> operationEnvironment [
	"What my operations share: the runner that admits them, their targets, the running limit of images (GtLWorkbenchOperationEnvironment). My root holds the workbench journal, which never creates its folder (ensureRootForTheWorkbenchJournal)."

	^ operationEnvironment ifNil: [ operationEnvironment := GtLWorkbenchOperationEnvironment workbench: self ]
]

{ #category : 'operations' }
GtLWorkbench >> operationVmSession [
	"The VM session my operations are made in: their ids name it (GtLOperationIds>>#tenure), and so do the lease and the Beacon log file; an image start begins a new one."

	^ system vmSessionId ifNil: [ 'vm' ]
]

{ #category : 'accessing' }
GtLWorkbench >> operationsOfWorkSessions [
	"The operations of my work sessions, also those read back from their journals, newest first; one not started yet comes first."

	^ (self workSessions flatCollect: [ :each | each operations ])
		asSortedCollection: [ :a :b | a startedAt isNil or: [ b startedAt notNil and: [ a startedAt >= b startedAt ] ] ]
]

{ #category : 'accessing' }
GtLWorkbench >> palette [
	^ palette
]

{ #category : 'operations' }
GtLWorkbench >> plannerAt: aKindKey [
	"A new planner of the registry's kind aKindKey, or nil: a GtLWorkbenchPlanner for a kind of the workbench target, a GtLWorkSessionPlanner for a kind of a work session."

	^ (self registry kindAt: aKindKey asSymbol ifAbsent: [ nil ])
		ifNotNil: [ :aKind | aKind plannerClass ifNotNil: [ :aClass | aClass new ] ]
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

	^ system privateDirectory
		/ ('root-' , ((SHA256 hashMessage: layout root fullName) hex first: 16))
]

{ #category : 'settings' }
GtLWorkbench >> problemOfSettings: theValues [
	"Why the settings of these keys cannot take these values (nil sets one back to its default), or nil: a key no setting has, a value its setting's type cannot convert (a text for a duration), a value of a kind the type does not take, or a value the type refuses, as it refuses one of settings.json. The text prints the value, never as JSON: a value of the wrong kind may have no JSON."

	theValues
		keysAndValuesDo: [ :aKey :aValue | 
			| aSetting aJson |
			aSetting := GtLWorkbenchSettings
					named: aKey
					ifNone: [ ^ 'no setting named ' , aKey printString ].
			aValue
				ifNotNil: [ aJson := [ aSetting type jsonOf: aValue ]
							on: Error
							do: [ :anError | ^ aSetting label , ': ' , aValue printString , ', not a ' , aSetting type name ].
					(aSetting type problemOfJson: aJson)
						ifNotNil: [ :aProblem | ^ aSetting label , ': ' , aJson printString , ', ' , aProblem ] ] ].
	^ nil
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
	"The profile the New session form and launchWorkSession start from: the first that is quick to provision and has no problems (GtLWorkbenchProfile>>#isForQuickStart), else the first profile."

	^ self profiles
		detect: [ :each | each isForQuickStart ]
		ifNone: [ self profiles first ]
]

{ #category : 'accessing' }
GtLWorkbench >> readOnlyReason [
	"Why this workbench image writes nothing, the one text every refusal shows, without a prefix of its own: it is deactivating, or another GT image manages its sessions (GtLWorkbenchLease>>#readOnlyReason); nil while it may write."

	^ self deactivatingReason ifNil: [ self lease readOnlyReason ]
]

{ #category : 'accessing' }
GtLWorkbench >> readOnlyRefusal [
	"What a refused change of this workbench image says: read-only, and why, while another GT image manages the sessions (readOnlyReason, which owns the reason); a workbench that is disabled or deactivating says only that; nil while it may write."

	^ self readOnlyReason
		ifNotNil: [ :aReason | 
			(self deactivatingReason isNil and: [ self lease isWithdrawn not ])
				ifTrue: [ 'read-only: ' , aReason ]
				ifFalse: [ aReason ] ]
]

{ #category : 'settings' }
GtLWorkbench >> readSettings [
	"A settings.json that cannot be read is a problem, as a journal line or a session.json that cannot be: the workbench runs on the default settings and never writes over the file (GtLWorkbenchSettingsFile>>#read)."

	settingsFile := GtLWorkbenchSettingsFile on: layout settingsFile.
	^ settingsFile read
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

{ #category : 'profiles' }
GtLWorkbench >> refreshLatestGtRelease [
	"Looks up the latest GT release in the background when it is due, and answers at once: for a New session form that is shown, launchWorkSession and listProfiles. Nothing is looked up while I may not create work sessions (createRefusal) or this image manages none (GtLWorkbenchActivation class>>#mayManageSessionsOf:)."

	self createRefusal ifNotNil: [ ^ self ].
	(GtLWorkbenchActivation mayManageSessionsOf: self) ifFalse: [ ^ self ].
	self system latestGtRelease refreshIfDue
]

{ #category : 'operations' }
GtLWorkbench >> refusalOfWorkbenchOperation: aKindKey [
	"The gate of an operation on the workbench target (GtLWorkbenchPlanner), read again at its admission from the lease file itself."

	^ (self deactivationRefusalOf: aKindKey)
		ifNil: [ self lease refusalReasonAtAdmission ]
]

{ #category : 'categories' }
GtLWorkbench >> refusalToChange: theCategories [
	"Only the lease holder writes categories.json, never over a file it could not read, and never in a root another workbench version wrote (rootProblem): there Delete leaves the category of the row it deleted in the file."

	self rootProblem ifNotNil: [ :aProblem | ^ aProblem ].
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
	"Delete frees the work session's ports, forgets its category and takes its target out of the operation environment."

	catalog remove: aWorkSession.
	aWorkSession operationTarget unregister.
	portAllocator releaseAllOf: aWorkSession name.
	self
		changeCategories: [ :theCategories | theCategories forget: aWorkSession name ]

]

{ #category : 'categories' }
GtLWorkbench >> renameCategory: anOldName to: aNewName [
	^ self
		changeCategories: [ :theCategories | theCategories rename: anOldName to: aNewName ]
]

{ #category : 'operations' }
GtLWorkbench >> resetAfterImageStart [
	"The objects of a snapshot in a new VM session: the saved monitor process stops, the lease is a new one, not asked for yet, the environment reads the machine again, and the operations of the earlier VM session stop (GtLOperationEnvironment>>#startNewVmSession:): their journal says they were interrupted, and the processes they owned are left as they are: an interrupted operation waits for the user. Each work session forgets the state it observed, so its first probe compares with its journal. The lease is not known until the monitor notes it (noteLease). A workbench saved while deactivated reads again what it read from disk, as liftDeactivation does, since its new lease is no longer withdrawn."

	[ monitor stop ] on: Error do: [ :anError | anError return: nil ].
	self isDeactivated ifTrue: [ self forgetWhatWasReadFromDisk ].
	lease := nil.
	self workSessions do: [ :each | each forgetTheObservedState ].
	system resetAfterImageStart.
	operationEnvironment
		ifNotNil: [ :anEnvironment | anEnvironment startNewVmSession: self operationVmSession ]
]

{ #category : 'agent' }
GtLWorkbench >> resolvedAgentEnvironmentFor: aSpec [
	"The values of the entries that are passed. Every agent the workbench starts gets its environment from here."

	^ (self agentEnvironmentOf: aSpec) passedVariables
]

{ #category : 'accessing' }
GtLWorkbench >> restoreEntries [
	"Every conversation of every work session, the latest of each work session first."

	^ self workSessions
		flatCollect: [ :aWorkSession | 
			aWorkSession agent conversations reversed
				collect: [ :aConversation | GtLRestoreEntry workSession: aWorkSession conversation: aConversation ] ]
]

{ #category : 'accessing' }
GtLWorkbench >> rootOriginText [
	"The image's workbench says what decided its folder (GtLWorkbenchRootChoice); one it replaced says why it is deactivated (where the image's workbench went); another was made on its root by a script or an example."

	^ (GtLWorkbenchActivation enablement decidesAbout: self)
		ifTrue: [ GtLWorkbenchActivation enablement rootChoice originText ]
		ifFalse: [ self deactivationReason
				ifNil: [ 'made on it by a script or an example (GtLWorkbench root:system:)' ] ]
]

{ #category : 'accessing' }
GtLWorkbench >> rootProblem [
	"Why this workbench refuses Create and every change of a setting or a category in its root folder, or nil: settings.json is of a newer format than this workbench reads, so another workbench version wrote the root. It is the one problem of the whole workbench, which its tool and the Start card show (createRefusal); the user chooses a new root folder. The rest goes on: every newer file is read-only on its own, a work session whose session.json is read-only refuses Rename, and Stop, Kill, Delete and the shutdowns of the quit policy still run on the rows whose processes are known. A root without settings.json is not recognised as one another version wrote."

	^ settingsFile isWrittenByANewerWorkbench
		ifTrue: [ 'this root folder was written by another workbench version: choose a new root folder' ]
		ifFalse: [ nil ]
]

{ #category : 'settings' }
GtLWorkbench >> saveSettings [
	"Answers why settings.json is not written, or nil: only the lease holder writes it, and never over a file that could not be read or that a newer workbench wrote (GtLWorkbenchSettingsFile>>#readProblem)."

	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	^ settingsFile write: settings
]

{ #category : 'initialization' }
GtLWorkbench >> setLayout: aLayout system: aSystem [
	layout := aLayout.
	system := aSystem.
	settings := self readSettings.
	portAllocator := GtLPortAllocator workbench: self.
	catalog := GtLWorkSessionCatalog workbench: self.
	monitor := GtLWorkbenchMonitor workbench: self.
	palette := GtLWorkSessionColorPalette default.
	registry := GtLOperationRegistry default.
	categoriesMutex := Mutex new.
	profiles := OrderedCollection new
]

{ #category : 'accessing' }
GtLWorkbench >> settings [
	^ settings
]

{ #category : 'settings' }
GtLWorkbench >> settingsFile [
	"settings.json: how it was read, the values it had that were not taken, and whether it may be written."

	^ settingsFile
]

{ #category : 'accessing' }
GtLWorkbench >> stateCountsText [
	"How many work sessions show each status, in the words of their badges (GtLStatusBadge), such as 2 Working · 1 Stopped."

	^ ' · '
		join: ((self workSessions collect: [ :each | each statusBadge label ]) asBag
				sortedCounts collect: [ :each | each key printString , ' ' , each value ])
]

{ #category : 'accessing' }
GtLWorkbench >> stateNote [
	"The note the Workbench tool and the Start card show under their header: why the workbench refuses to act (createRefusal), also that it does not list its work sessions while it lists none; how to start one while there is none; empty otherwise."

	self createRefusal
		ifNotNil: [ :aReason | 
			^ (self rootProblem isNil and: [ self workSessions isEmpty ])
				ifTrue: [ aReason asString , '; this image does not list them' ]
				ifFalse: [ aReason asString ] ].
	^ self workSessions
		ifEmpty: [ 'No work sessions yet: New session… starts one with its own GT image and agent' ]
		ifNotEmpty: [ '' ]
]

{ #category : 'operations' }
GtLWorkbench >> stopAllBlocking [
	"For a script, which cannot confirm (GtLStopAll>>#beWithoutConfirmation): answers what is left, the work sessions still busy or alive, among them those whose Shut down would lose work. Not in the UI process."

	^ ((GtLStopAll workbench: self)
		beWithoutConfirmation;
		run) left
]

{ #category : 'operations' }
GtLWorkbench >> stopAllInFlight [
	"The Stop all that runs now, on the workbench target or beside an operation that holds it, or nil."

	| aRunner |
	aRunner := self operationEnvironment runner.
	{self operationEnvironment workbenchTarget id.
		GtLWorkbenchOperationTarget besideId}
		do: [ :anId | 
			(aRunner holderOf: anId)
				ifNotNil: [ :anOperation | anOperation plan kindKey asString = 'stopAll' ifTrue: [ ^ anOperation ] ] ].
	^ nil
]

{ #category : 'accessing' }
GtLWorkbench >> stopAllRefusal [
	"Why Stop all is disabled, or nil."

	self isReadOnly ifTrue: [ ^ 'read-only' ].
	^ (GtLStopAll workbench: self) liveWorkSessions isEmpty
		ifTrue: [ 'no live work session' ]
]

{ #category : 'operations' }
GtLWorkbench >> stopAllTarget [
	"Stop all must always work: it runs on the workbench target, unless an operation still holds that target after Stop all cancelled it and waited (a Delete unused, a change of a setting, that has not ended); then on the target beside it (GtLWorkbenchOperationTarget class>>#besideTheWorkbenchTargetIn:), journaled in the same root journal."

	self workbenchOperationInFlight
		ifNil: [ ^ self operationEnvironment workbenchTarget ].
	^ self operationEnvironment stopAllTarget
]

{ #category : 'actions' }
GtLWorkbench >> stopWorkbenchMcpToolsServiceKeepingItsPort [
	workbenchMcpToolsService ifNotNil: [ :aService | aService stopKeepingThePort ]
]

{ #category : 'operations' }
GtLWorkbench >> submitWorkbenchPlan: aPlan [
	"As submitWorkbenchPlan:confirmed:, with no person confirming."

	^ self submitWorkbenchPlan: aPlan confirmed: nil
]

{ #category : 'operations' }
GtLWorkbench >> submitWorkbenchPlan: aPlan confirmed: aDigestOrNil [
	"An operation on the workbench target, asked by whoever this process says asks (GtLOperationRequester), with the digest of the plan a person confirmed, or nil: a plan that loses work (Stop all made for a person, whose steps show what its Shut downs lose) runs only with it. The root holds the target's journal, which never creates its folder (ensureRootForTheWorkbenchJournal). A plan refused when it was made is refused with its reason."

	self ensureRootForTheWorkbenchJournal.
	^ self operationEnvironment runner
		submit: aPlan
		confirmed: aDigestOrNil
		requester: GtLOperationRequester value
		cause: nil
		parent: nil
]

{ #category : 'activation' }
GtLWorkbench >> sweepAgentEnvironmentFiles [
	"The wrapper deletes the environment file it reads, and a launch that ends without a started agent deletes it too; a workbench image that stopped during a launch leaves it behind. Only the files of this workbench's runs that ended or never started go, from this workbench's own private directory, and the directory itself once it is empty: nothing else removes it. Answers what it could not delete."

	| aDirectory theProblems |
	theProblems := OrderedCollection new.
	aDirectory := self privateDirectory.
	(self mayWrite and: [ aDirectory exists ]) ifFalse: [ ^ theProblems ].
	(aDirectory files select: [ :each | each extension = 'env' ])
		do: [ :aFile | 
			(self endedRunOfEnvironmentFile: aFile)
				ifNotNil: [ [ system host deleteTree: aFile ]
						on: Error
						do: [ :anError | 
							theProblems
								add: 'agent environment file ' , aFile basename , ' not deleted: '
										, anError messageText asString ] ] ].
	[ aDirectory hasChildren ifFalse: [ aDirectory delete ] ]
		on: Error
		do: [ :anError | 
			theProblems
				add: 'private directory ' , aDirectory basename , ' not deleted: '
						, anError messageText asString ].
	^ theProblems
]

{ #category : 'operations' }
GtLWorkbench >> sweepCreatingFolders [
	"The folders a Create made under creating and never renamed into the sessions folder, since the image quit in its folder step: only the lease holder removes them, never one that a Create of this image still makes. They hold at most a session.json. Answers what it could not remove."

	| theProblems |
	theProblems := OrderedCollection new.
	(self mayWrite and: [ layout creatingDirectory exists ])
		ifFalse: [ ^ theProblems ].
	layout creatingDirectory directories
		do: [ :each | 
			(self isMakingTheFolderOf: each basename)
				ifFalse: [ [ system host deleteTree: each ]
						on: Error
						do: [ :anError | 
							theProblems
								add: 'creating/' , each basename , ' is not removed: ' , anError messageText asString ] ] ].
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
			anEntry := GtLTrashEntry on: each host: system host.
			(anEntry isMovedBy: self)
				ifFalse: [ [ anEntry finishIn: self ]
						on: Error
						do: [ :anError | 
							theProblems
								add: 'trash/' , each basename , ' is not finished: ' , anError messageText asString ] ] ].
	^ theProblems
]

{ #category : 'accessing' }
GtLWorkbench >> system [
	^ system
]

{ #category : 'accessing' }
GtLWorkbench >> terminalApplication [
	"Opens terminals for actions outside a work session's spec, such as a Claude folder's login; ACP profiles have no terminal application of their own."

	^ terminalApplication
		ifNil: [ self system host defaultTerminalApplication ]
]

{ #category : 'accessing' }
GtLWorkbench >> terminalApplication: aTerminalApplication [
	terminalApplication := aTerminalApplication
]

{ #category : 'accessing' }
GtLWorkbench >> timeOfJournalLine: aLine [
	^ (GtLWorkbenchJournalLineRow timeOf: (aLine at: 'time' ifAbsent: [ nil ]))
		ifNil: [ DateAndTime epoch ]
]

{ #category : 'categories' }
GtLWorkbench >> toggleCategory: aName [
	"Folds a category the Sessions list shows open, or unfolds one it shows folded."

	^ self foldCategory: aName collapsed: (self isCategoryCollapsed: aName) not
]

{ #category : 'accessing' }
GtLWorkbench >> uiMemory [
	"What the tools remember in this image only: the New session draft and its form's size, the folds of the Sessions list while this image may not write them."

	^ uiMemory ifNil: [ uiMemory := GtLWorkbenchUiMemory new ]
]

{ #category : 'api' }
GtLWorkbench >> unusedAge [
	^ 7 days
]

{ #category : 'api' }
GtLWorkbench >> unusedForAWeek [
	^ self unusedSince: system now - self unusedAge
]

{ #category : 'api' }
GtLWorkbench >> unusedSince: aDateAndTime [
	"The work sessions whose gate allows Delete and that nobody used since aDateAndTime: their lastUsed, which counts the creation too, is earlier."

	^ self workSessions
		select: [ :each | 
			(each status allows: #delete)
				and: [ each lastUsed notNil and: [ each lastUsed < aDateAndTime ] ] ]
]

{ #category : 'settings' }
GtLWorkbench >> useBedrockSettingsOf: aBedrockSetup [
	"Its profile, region, model ids and login refresh become the workbench's Bedrock settings, for the work sessions created from now on. Answers the reason when refused."

	^ self writeSettings: (settings bedrockValuesOf: aBedrockSetup)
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

{ #category : 'journal' }
GtLWorkbench >> workSessionNamesIn: aReading [
	"The name of the work session of each operation of a reading of the workbench target's journal, by its plan's target id: the name a plan journaled for its target (a deleted work session keeps it), else the name of the work session with that id."

	| theNamesById theNames |
	theNamesById := Dictionary new.
	self workSessions do: [ :each | theNamesById at: each id put: each name ].
	aReading operations
		do: [ :each | 
			(each plan notNil and: [ each plan request isDictionary ])
				ifTrue: [ (each plan request at: 'workSession' ifAbsent: [ nil ])
						ifNotNil: [ :aName | theNamesById at: each plan targetId put: aName ] ] ].
	theNames := Dictionary new.
	aReading operations
		do: [ :each | 
			each plan
				ifNotNil: [ :aPlan | 
					(theNamesById at: aPlan targetId ifAbsent: [ nil ])
						ifNotNil: [ :aName | theNames at: each id put: aName ] ] ].
	^ theNames
]

{ #category : 'accessing' }
GtLWorkbench >> workSessionWithId: aString ifNone: aBlock [
	^ self workSessions detect: [ :each | each id = aString ] ifNone: aBlock
]

{ #category : 'accessing' }
GtLWorkbench >> workSessions [
	^ catalog workSessions
]

{ #category : 'workbench MCP tools' }
GtLWorkbench >> workbenchAgent [
	^ GtLWorkbenchAgent workbench: self
]

{ #category : 'workbench MCP tools' }
GtLWorkbench >> workbenchAgentFolder [
	"A workbench whose root is not on the disk keeps the default folder on the root's file system, under its environment's home: an example that forgets to set the folder never writes into the real home."

	^ settings workbenchAgentFolder
		ifNil: [ (layout hasDefaultWorkbenchAgentFolder
				and: [ layout root fileSystem isDiskFileSystem not ])
				ifTrue: [ layout root fileSystem
						referenceTo: (system agentHome / 'gt' / 'Claude-workbench') path ]
				ifFalse: [ layout workbenchAgentFolder ] ]
		ifNotNil: [ :aName | layout root fileSystem referenceTo: aName ]
]

{ #category : 'menu' }
GtLWorkbench >> workbenchAgentLoginRefusal [
	"Why the Actions menu's login of the workbench agent is disabled, or nil: the workbench agent has no Claude login (GtLWorkbenchAgent>>#claudeLoginRefusal), or its script cannot be written under the root (GtLClaudeLogin>>#refusal)."

	^ self workbenchAgent claudeLoginRefusal
		ifNil: [ self workbenchAgent claudeLogin refusal ]
]

{ #category : 'accessing' }
GtLWorkbench >> workbenchImageVersion [
	^ GtLInstallationVersion of: system workbenchImageDirectory
]

{ #category : 'workbench MCP tools' }
GtLWorkbench >> workbenchMcpToolsService [
	^ workbenchMcpToolsService ifNil: [ workbenchMcpToolsService := GtLWorkbenchMcpToolsService workbench: self ]
]

{ #category : 'operations' }
GtLWorkbench >> workbenchOperationInFlight [
	"The operation that holds the workbench target (Stop all, Delete unused, a change of a setting), or nil."

	^ self operationEnvironment runner
		holderOf: self operationEnvironment workbenchTarget id
]

{ #category : 'operations' }
GtLWorkbench >> workbenchPlanOf: aKindKey for: aRequest [
	"The plan of the registry's kind aKindKey on the workbench target."

	^ (self workbenchPlannerAt: aKindKey)
		planFor: aRequest
		on: self operationEnvironment workbenchTarget
]

{ #category : 'operations' }
GtLWorkbench >> workbenchPlannerAt: aKindKey [
	"A new planner of the registry's kind aKindKey on the workbench target (Stop all, Delete unused, Change a setting), or nil."

	^ (self registry kindAt: aKindKey asSymbol ifAbsent: [ nil ])
		ifNotNil: [ :aKind | aKind isOnTheWorkbench ifTrue: [ aKind plannerClass new ] ifFalse: [ nil ] ]
]

{ #category : 'settings' }
GtLWorkbench >> writeSettings: theValues [
	"Sets the settings of these keys to these values (nil: back to the default) and writes settings.json, for the writers that set a setting themselves rather than through a change of the Settings view (change:to:): the one-shot quit override, the Bedrock settings, the workbench MCP tools' port. The values in memory change only when the file is written, and the write forgets what the read refused (GtLWorkbenchSettingsFile>>#write:). Answers why nothing changed, or nil."

	| aWritten |
	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	(self problemOfSettings: theValues) ifNotNil: [ :aProblem | ^ aProblem ].
	aWritten := settings copy.
	theValues keysAndValuesDo: [ :aKey :aValue | aWritten at: aKey put: aValue ].
	(settingsFile write: aWritten) ifNotNil: [ :aReason | ^ aReason ].
	theValues keysAndValuesDo: [ :aKey :aValue | settings at: aKey put: aValue ].
	^ nil
]
