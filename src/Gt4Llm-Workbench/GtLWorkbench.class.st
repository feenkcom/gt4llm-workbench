"
I am the Agent Workbench: the root object and the API of the work sessions kept under one root folder.

A work session is one task with its own GT image (its agent image) and its own coding agent. I create work sessions from a request ({{gtMethod:GtLWorkbench>>#newRequest}}, {{gtMethod:GtLWorkbench>>#create:}}), list those my catalog reads from the root ({{gtMethod:GtLWorkbench>>#workSessions}}, {{gtClass:GtLWorkSessionCatalog}}), and run the operations of the whole workbench: Stop all ({{gtClass:GtLStopAll}}), Delete unused ({{gtMethod:GtLWorkbench>>#deleteUnusedSince:}}) and the change of a setting ({{gtMethod:GtLWorkbench>>#change:to:}}). The operations of one work session (start, stop, prompt, delete) are sent to its {{gtClass:GtLWorkSession}}. My API answers operations, never remote results, so the UI, scripts and the workbench tools act the same way.

I hold the layout of the root ({{gtClass:GtLWorkbenchLayout}}), the profiles new requests start from ({{gtClass:GtLWorkbenchProfile}}), the settings ({{gtClass:GtLWorkbenchSettings}}), my environment, the outside world as parts an example can replace by fakes ({{gtClass:GtLWorkbenchEnvironment}}), the port allocator ({{gtClass:GtLPortAllocator}}), the lease ({{gtClass:GtLWorkbenchLease}}) and the monitor ({{gtClass:GtLWorkbenchMonitor}}). Only the workbench image that holds the lease writes under the root; another one on the same root is read-only and says why ({{gtMethod:GtLWorkbench>>#readOnlyReason}}). My announcer tells open tools what changed ({{gtClass:GtLWorkbenchWorkSessionsChanged}}, {{gtClass:GtLWorkbenchSettingsChanged}}). While I hold the lease and the setting writesBeaconLogs is on, I write a Beacon log of what my operations, the MCP tool calls, the host calls, the lease, the ports and the monitor did to the root's `logs/`, one file `beacon-workbench-<VM session>-<instance>.jsonl` per VM session ({{gtMethod:GtLWorkbench>>#beaconLogFile}}).

Scripts take the image's own workbench from {{gtMethod:GtLWorkbenchActivation class>>#workbench}}, which says why when there is none. A script or an example builds another workbench on a root of its own with {{gtMethod:GtLWorkbench class>>#root:environment:}} and activates it with {{gtMethod:GtLWorkbenchActivation class>>#activate:}}.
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
		'operationEnvironment',
		'registry',
		'workbenchToolsService',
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
		'beaconLogReaders'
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

{ #category : 'operations' }
GtLWorkbench class >> imageCapacityName [
	^ 'images'
]

{ #category : 'quit policy' }
GtLWorkbench class >> kindsOfTheQuitPolicy [
	"What a workbench being disabled still admits: Stop all and the shutdowns it runs."

	^ #(#shutdown #stopAll)
]

{ #category : 'instance creation' }
GtLWorkbench class >> layout: aLayout environment: anEnvironment [
	^ self new setLayout: aLayout environment: anEnvironment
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
	"The entry points (home card, workbench tools, workbench tools service, image startup) activate the workbench through GtLWorkbenchActivation>>activatedWorkbench: the lease, the trash sweep, the folders a cut Create left in creating, a descriptor scan, the sweep of agent environment files left by ended runs, then the monitor, which probes and reconnects in the background (never in a UI or MCP request process), and the workbench tools service of the settings. One workbench image per root: while another live workbench image holds the lease, or while I am deactivated, nothing is activated and the reason is in the monitor's errors, which the workbench tool shows. Answers self; again is harmless."

	monitor isRunning ifTrue: [ ^ self ].
	self lease acquire ifFalse: [ ^ self noteActivationRefused ].
	self sweepTrash do: [ :each | monitor noteError: each ].
	self sweepCreatingFolders do: [ :each | monitor noteError: each ].
	catalog scan.
	self sweepAgentEnvironmentFiles do: [ :each | monitor noteError: each ].
	monitor start.
	(self mayWrite and: [ settings workbenchToolsPort notNil ])
		ifTrue: [ [ self workbenchToolsService restore ]
				on: Error
				do: [ :anError | 
					monitor
						noteError: 'workbench tools service not restored: ' , anError messageText asString ] ].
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
	^ aWorkSession currentConversation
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

{ #category : 'workbench tools' }
GtLWorkbench >> addWorkbenchToolsTo: aMcpServer [
	"Uses only tools and addTools:, which release v1.1.721 has too; it lacks GtLMcpServer>>addToolsUnlessServed:. Adding again adds no duplicates."

	| theServedNames |
	theServedNames := (aMcpServer tools collect: [ :each | each name ]) asSet.
	aMcpServer
		addTools: ((GtLWorkbenchTool allFor: self)
				reject: [ :each | theServedNames includes: each name ]) asArray
]

{ #category : 'admitting' }
GtLWorkbench >> admissionRefusalReasonFor: anOperation [
	"Read at every admission, from the lease file itself. While I am being deactivated, only the operations of my quit policy are admitted (kindsOfTheQuitPolicy). The typed actions name the host intent they need (GtLAction>>#hostIntent), so a plan the host cannot run is refused already when it is made (GtLPlan>>#add:)."

	(self deactivationRefusalOf: anOperation kindKey)
		ifNotNil: [ :aReason | ^ aReason ].
	^ self lease refusalReasonAtAdmission
]

{ #category : 'agent environment' }
GtLWorkbench >> agentEnvironmentEntriesFor: aSpec [
	"Every variable an agent of aSpec gets or is denied, with where it comes from. The session's own names come first; the agent kind adds its setup's names, the MCP servers the names their entries refer to as ${NAME}; inherited values are the workbench image's; the agent kind's settings entries follow, and the names it removes are dropped last: the session's own names may inherit the Bedrock names. The env keys of the agent folder's Claude settings follow, as Claude Code reads them there, not passed. HOME is never the workbench image's: unless the session sets it literally, it is the agent home."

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

{ #category : 'beacon' }
GtLWorkbench >> applyBeaconLogSetting [
	"While I hold my lease, my Beacon log follows writesBeaconLogs: on, my observer emits and appends to beaconLogFile; off, it emits and writes nothing. Without the lease nothing is written under my root. A file that cannot be written is a problem of the observer and stops nothing. Answers my observer, nil before my lease was first taken."

	| anObserver |
	anObserver := self beaconObserver.
	self lease state = #held
		ifFalse: [ anObserver ifNotNil: [ anObserver stopWriting ].
			^ anObserver ].
	anObserver ifNil: [ anObserver := self startBeaconObserver ].
	settings writesBeaconLogs
		ifTrue: [ anObserver enableEmitting.
			[ anObserver writeTo: self beaconLogFile ]
				on: Error
				do: [ :anError | 
					anObserver noteProblem: anError.
					anError return: nil ] ]
		ifFalse: [ anObserver
				disableEmitting;
				stopWriting ].
	^ anObserver
]

{ #category : 'claude' }
GtLWorkbench >> awsConfiguration [
	"The AWS configuration of the agent home, where Bedrock values come from when the workbench sets none."

	^ GtLAwsConfiguration in: self agentHome
]

{ #category : 'beacon' }
GtLWorkbench >> beaconFilesIn: aWorkSession [
	"The Beacon files of a work session's logs."

	^ self beaconFilesInFolder: aWorkSession directory
]

{ #category : 'beacon' }
GtLWorkbench >> beaconFilesInFolder: aSessionFolder [
	| aLogs |
	aLogs := aSessionFolder / 'logs'.
	aLogs exists ifFalse: [ ^ #() ].
	^ aLogs files
		select: [ :each | (each basename beginsWith: 'beacon-') and: [ each extension = 'jsonl' ] ]
]

{ #category : 'beacon' }
GtLWorkbench >> beaconLogFile [
	"This workbench object's file: one per role, VM session and the instance part of my operation environment's ids (GtLOperationIds>>#instance, which the plans the core makes for me carry; a work session operation's id has none), appended to after an activation again. Two workbench objects of one VM session on one root, such as one that took the other's stale lease over, never write one file."

	^ layout logsDirectory
		/ ('beacon-workbench-' , self operationVmSession , '-'
				, self operationEnvironment ids instance , '.jsonl')
]

{ #category : 'beacon' }
GtLWorkbench >> beaconLogFiles [
	"Every Beacon log file under my root, the workbench image's and those kept from work sessions, newest first."

	| theDirectory |
	theDirectory := layout logsDirectory.
	theDirectory exists ifFalse: [ ^ #() ].
	^ ((theDirectory allChildren
		select: [ :each | 
			each isFile
				and: [ (each basename beginsWith: 'beacon-') and: [ each extension = 'jsonl' ] ] ])
		asSortedCollection: [ :a :b | 
			a modificationTime > b modificationTime
				or: [ a modificationTime = b modificationTime and: [ a basename >= b basename ] ] ])
		asArray
]

{ #category : 'accessing' }
GtLWorkbench >> beaconLogReaders [
	"A reader per Beacon log file (beaconLogFiles), kept while its file has the size and modification time it had when read, so that the Log view parses again only a file that changed."

	| theOld theReaders |
	theOld := beaconLogReaders ifNil: [ Dictionary new ].
	theReaders := Dictionary new.
	^ self beaconLogFiles
		collect: [ :each | 
			| aReader |
			aReader := theOld
					at: each fullName
					ifPresent: [ :anOld | anOld isCurrent ifTrue: [ anOld ] ifFalse: [ nil ] ]
					ifAbsent: [ nil ].
			aReader ifNil: [ aReader := GtLBeaconLogReader file: each ].
			theReaders at: each fullName put: aReader.
			beaconLogReaders := theReaders.
			aReader ]
]

{ #category : 'beacon' }
GtLWorkbench >> beaconObserver [
	"My Beacon observer (GtLBeaconObserver) in my operation environment, once my lease was taken; nil before."

	operationEnvironment ifNil: [ ^ nil ].
	^ operationEnvironment observers
		detect: [ :each | (each isKindOf: GtLBeaconObserver) and: [ each origin == self ] ]
		ifNone: [ nil ]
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
	"The running images of my work sessions and the admitted operations that start one, against the settings' maxRunningImages: an operation that starts an image takes a place at admission, in the runner's mutex, and gives it back at its end."

	^ self operationEnvironment capacityAt: self class imageCapacityName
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
		ifNil: [ foldsInMemory := nil ]
		ifNotNil: [ :aReason | theCategories foldsInMemory: foldsInMemory ].
	^ theCategories
]

{ #category : 'categories' }
GtLWorkbench >> categoriesMutex [
	"Made on first use by a workbench built before the mutex existed (code loaded into a running workbench image)."

	^ categoriesMutex ifNil: [ categoriesMutex := Mutex new ]
]

{ #category : 'settings' }
GtLWorkbench >> change: aSetting to: aString [
	"Answers the reason when the change is refused or fails, nil when it is done: a change of a setting is an operation on the workbench target (GtLChangeSettingPlanner); if it is interrupted, its undo sets the old value again. The answer waits for the operation's end, at most the Stop all timeout, so that a settings.json that cannot be written reaches the caller; only the lease holder writes it. The Settings view updates on a change: a setup type offered or no longer offered brings or hides its settings."

	| aPlan anOperation |
	self mayWrite ifFalse: [ ^ self readOnlyRefusal ].
	aPlan := self
			workbenchPlanOf: #changeSetting
			for: (Dictionary new
					at: 'setting' put: aSetting key asString;
					at: 'text' put: aString;
					yourself).
	aPlan refusal ifNotNil: [ :aReason | ^ aReason ].
	anOperation := self submitWorkbenchPlan: aPlan.
	self waitForTheEndOf: anOperation.
	(anOperation isEnded and: [ anOperation isDone not ])
		ifTrue: [ ^ anOperation reason ifNil: [ anOperation summary ] ].
	^ nil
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

{ #category : 'operations' }
GtLWorkbench >> checkImageStartAllowed [
	"A deactivated workbench starts no image, also for an operation admitted before (GtLImageController>>#start:)."

	self deactivationReason
		ifNotNil: [ :aReason | self error: 'no image is started: ' , aReason ]
]

{ #category : 'operations' }
GtLWorkbench >> childOperationsOf: anOperation [
	"The child operations anOperation's steps ran (their outputs childOperation and childOperations), as the runner knows them; a child refused before its admission is only in its step's outputs."

	| theIds |
	theIds := OrderedCollection new.
	anOperation outputs keys asSortedCollection
		do: [ :anIndex | 
			| theOutputs |
			theOutputs := anOperation outputs at: anIndex.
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
	^ 'Sessions (' , self workSessions size printString , ')'
		, (self stateCountsText ifNotEmpty: [ :aText | ' · ' , aText ])
]

{ #category : 'api' }
GtLWorkbench >> create: aRequest [
	^ self create: aRequest previewed: aRequest preview
]

{ #category : 'api' }
GtLWorkbench >> create: aRequest previewed: aCreateOperation [
	"Submits the operation whose steps were shown (its builder already ran), asked by whoever submits it now. An operation submitted before is refused by a record of its own and stays as it is. A plan the host refuses (a step whose intent it has not built) or a request with problems is refused before the catalogue holds its work session: a refused Create adds no row."

	| aQueue theProblems |
	aCreateOperation isRefused ifTrue: [ ^ aCreateOperation ].
	aQueue := aCreateOperation workSession queue.
	(aQueue isNew: aCreateOperation)
		ifFalse: [ ^ aQueue submit: aCreateOperation gate: [ nil ] ].
	aCreateOperation plan refusal
		ifNotNil: [ :aReason | 
			aCreateOperation refuseUnsubmitted: aReason.
			^ aCreateOperation ].
	theProblems := aRequest validate.
	theProblems
		ifNotEmpty: [ aCreateOperation
				refuseUnsubmitted: ('; ' join: (theProblems collect: [ :each | each text ])).
			^ aCreateOperation ].
	aCreateOperation requestedBy: GtLOperationRequester value.
	catalog add: aCreateOperation workSession.
	self ensureRootForTheWorkbenchJournal.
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
GtLWorkbench >> defaultProfile [
	^ self profiles first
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

{ #category : 'beacon' }
GtLWorkbench >> emitBeaconSignal: aSignal [
	"Through my observer, once my lease was taken; nothing before. Answers aSignal."

	self beaconObserver ifNotNil: [ :anObserver | anObserver emit: aSignal ].
	^ aSignal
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

{ #category : 'operations' }
GtLWorkbench >> ensureRootForTheWorkbenchJournal [
	"Create journals in the workbench journal, the root's journal.jsonl, before its folder step makes the root's first folders: a journal never creates its folder, so the lease holder makes the root here. A root it cannot make leaves the Create refused by its journal."

	self mayWrite ifFalse: [ ^ self ].
	[ environment host ensureFolder: layout root ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'accessing' }
GtLWorkbench >> environment [
	^ environment
]

{ #category : 'form choices' }
GtLWorkbench >> exampleFormChoiceClasses [
	^ exampleFormChoiceClasses ifNil: [ #() ]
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
	foldsInMemory := theFolds.
	self announceCategoriesChanged.
	^ aReason
]

{ #category : 'accessing' }
GtLWorkbench >> forgetNewSessionDraft: aRequest [
	newSessionDraft == aRequest ifTrue: [ newSessionDraft := nil ]

]

{ #category : 'reading' }
GtLWorkbench >> forgetWhatWasReadFromDisk [
	"An earlier version of this code may have made the work sessions, their conversations and journals, the settings and the lists of conversations to continue, and this code may have been loaded while I was disabled: they are read again, the rows by the next scan, and the monitor probes them at its next tick. The open tools keep me, and the scan announces the new rows."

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

{ #category : 'formats' }
GtLWorkbench >> formatMigrationBackupDirectory [
	"One folder per workbench image run for the files it migrates: backups/format-migration-<stamp>, the relative paths of the files under the root kept inside."

	^ formatMigrationBackupDirectory
		ifNil: [ formatMigrationBackupDirectory := layout backupsDirectory
					/ ('format-migration-' , (environment idGenerator stampOf: environment now)) ]
]

{ #category : 'formats' }
GtLWorkbench >> formatMigrationBackupOf: aFile [
	"Where a durable file of an older format is copied once, before this workbench image first writes it in the current format; nil for a file outside the root, whose owner keeps the copy."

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
		tooltip: 'Workbench actions: new session, stop all, delete the unused work sessions';
		icon: BrGlamorousVectorIcons hamburger;
		id: #'workbench-actions';
		priority: 5;
		menuItemsForObject: self fromTarget: GtLWorkbenchActionTarget
]

{ #category : 'views' }
GtLWorkbench >> gtBeaconLogFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Log';
		priority: 72;
		question: 'What did this workbench image do, signal by signal: which operations and steps ran how long, which MCP tool calls, host calls, lease and port changes and monitor cycles happened? One Beacon log file per start of the workbench image, newest first, with its size; its signals, grouped per operation and call, are read when its row is expanded.';
		items: [ self beaconLogReaders ];
		children: [ :each | each logChildren ];
		column: 'Time'
			text: [ :each | each logTimeText ]
			width: 110;
		column: 'Signal'
			text: [ :each | each logSignalText ]
			width: 220;
		column: 'Key'
			text: [ :each | each logKeyText ]
			width: 200;
		column: 'What' text: [ :each | each logWhatText ];
		column: 'Duration'
			text: [ :each | each logDurationText ]
			width: 80;
		actionUpdateButton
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
				'Backups of older formats' -> layout backupsDirectory.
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
		menuDisable: [ self workbenchAgent claudeLoginRefusal notNil ];
		menuItemPreview: [ self workbenchAgent claudeLoginRefusal
				ifNil: [ 'Terminal with /login into the Claude folder '
						, self workbenchAgent claudeLogin folderName ]
				ifNotNil: [ :aReason | self menuReasonOf: aReason ] ];
		action: [ self workbenchAgent claudeLogin ifNotNil: [ :aLogin | aLogin open ] ]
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
GtLWorkbench >> gtServeWorkbenchToolsActionFor: anAction [
	<gtAction>
	^ anAction button
		target: GtLWorkbenchActionTarget;
		label: 'Serve workbench tools on port ' , self workbenchToolsService proposedPort printString;
		id: #'workbench-serve-workbench-tools';
		priority: 50;
		menuItemGroup: (self class menuGroupNamed: #'Workbench agent');
		menuDisable: [ self isReadOnly or: [ self workbenchToolsService isRunning ] ];
		menuItemPreview: [ self workbenchToolsService isRunning
				ifTrue: [ 'serving on port ' , self workbenchToolsService port printString ]
				ifFalse: [ self isReadOnly ifTrue: [ 'read-only' ] ifFalse: [ '' ] ] ];
		action: [ self workbenchToolsService startOnPort: self workbenchToolsService proposedPort ]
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
GtLWorkbench >> gtTypedRecordTypesFor: aView [
	<gtView>
	^ aView forward
		title: 'Record types';
		priority: 81;
		question: 'Which name does each persisted strategy have in the files, and which older names does it still read?';
		object: [ GtLRecordTypes new
				builtInPackageNames: GtLWorkbenchPackages workbenchPackageNames;
				yourself ];
		view: #gtTypesFor:
]

{ #category : 'gt-extensions' }
GtLWorkbench >> gtWorkSessionsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Table';
		priority: 15;
		question: 'Which work sessions exist, in which state, what does each agent do now, how much context and how many output tokens has it used, and which sessions are older than the workbench image?';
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
		updateWhen: GtLWorkbenchWorkSessionsChanged , GtLWorkSessionChanged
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

{ #category : 'beacon' }
GtLWorkbench >> keepBeaconFilesInFolder: aSessionFolder named: aName [
	"The Beacon files of the logs of a work session folder (in place, or in the trash) move to logs/sessions/<aName>/ under my root, a name already there getting a unique suffix. Answers the files moved."

	| theFiles aDirectory |
	theFiles := self beaconFilesInFolder: aSessionFolder.
	theFiles ifEmpty: [ ^ #() ].
	aDirectory := environment host
			ensureFolder: layout logsDirectory / 'sessions' / aName.
	^ theFiles
		collect: [ :each | 
			| aTarget |
			aTarget := aDirectory / each basename.
			aTarget exists
				ifTrue: [ aTarget := aDirectory
							/ (each basenameWithoutExtension , '-' , UUID new asString36 , '.jsonl') ].
			environment host rename: each to: aTarget.
			aTarget ]
]

{ #category : 'beacon' }
GtLWorkbench >> keepBeaconFilesOf: aWorkSession [
	"Every Beacon file is kept (the workbench deletes none): before its folder goes, the Beacon files of a work session's logs move to logs/sessions/<name>/ under my root. Answers the files moved."

	^ self
		keepBeaconFilesInFolder: aWorkSession directory
		named: aWorkSession name asString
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
GtLWorkbench >> leaseFact [
	"The lease as the operations read it: this image holds it while it may write (also a workbench that never asked for it, while no live workbench image holds it); else the VM session and the holder id that hold lease.lock, and whether its holder is stale. Reads lease.lock: the monitor notes it in each cycle (noteLease)."

	| aHolder |
	self mayWrite
		ifTrue: [ ^ GtLLeaseFact
				holder: self operationVmSession
				id: self lease holderId
				stale: false ].
	aHolder := [ self lease currentHolder ] on: Error do: [ :anError | anError return: nil ].
	aHolder ifNil: [ ^ GtLLeaseFact holder: nil stale: true ].
	^ GtLLeaseFact
		holder: (aHolder at: 'vmSessionId' ifAbsent: [ nil ])
		id: (aHolder at: 'holderId' ifAbsent: [ nil ])
		stale: ([ self lease isStale: aHolder ] on: Error do: [ :anError | anError return: true ])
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

{ #category : 'activation' }
GtLWorkbench >> notActivatedReason [
	"Why activate left me inactive: I am deactivated, or another live workbench image holds my root's lease (one workbench image per root)."

	^ 'not activated: '
		, (self deactivationReason
				ifNil: [ (self lease readOnlyReason ifNil: [ GtLWorkbenchLease anotherWorkbenchImageText ])
						, '; one workbench image per root: quit the other workbench image, or activate again once its lease is stale' ])
]

{ #category : 'activation' }
GtLWorkbench >> noteActivationRefused [
	monitor noteError: self notActivatedReason
]

{ #category : 'lease' }
GtLWorkbench >> noteLease [
	"The monitor's note of the lease, in each cycle: only the lease holder runs operations; another holder noted stops this image's operations at once, without undo, and a holder change makes every target restore again (GtLOperationEnvironment>>#noteLease:)."

	self operationEnvironment noteLease: self leaseFact
]

{ #category : 'lease' }
GtLWorkbench >> noteLeaseTakenFrom: aPreviousHolderOrNil [
	"This image now holds the lease: one leaseTaken line in the workbench target's journal, with the holder and VM session it took the lease from when it took a stale one over, and the lease noted at once."

	| aData |
	self noteLease.
	aData := OrderedDictionary new
			at: 'holderId' put: self lease holderId;
			at: 'vmSession' put: self operationVmSession;
			at: 'previousHolderId' put: (aPreviousHolderOrNil ifNotNil: [ :aHolder | aHolder at: 'holderId' ifAbsent: [ nil ] ]);
			at: 'previousVmSession' put: (aPreviousHolderOrNil ifNotNil: [ :aHolder | aHolder at: 'vmSessionId' ifAbsent: [ nil ] ]);
			yourself.
	[ self journal appendOther: 'leaseTaken' time: self environment now data: aData ]
		on: GtLJournalUnavailable
		do: [ :anError | anError return: nil ]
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

{ #category : 'operations' }
GtLWorkbench >> operationEnvironment [
	"What my operations share: the runner that admits them, their targets, the capacity of running images (GtLWorkbenchOperationEnvironment). My root holds the workbench journal, which never creates its folder (ensureRootForTheWorkbenchJournal)."

	^ operationEnvironment ifNil: [ operationEnvironment := GtLWorkbenchOperationEnvironment workbench: self ]
]

{ #category : 'operations' }
GtLWorkbench >> operationVmSession [
	"The VM session my operations are made in: their ids start with it, and an image start begins a new one."

	^ environment vmSessionId ifNil: [ 'vm' ]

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
	"A settings.json that cannot be read is a problem, as a journal line or a session.json that cannot be: the workbench runs on the default settings and never writes over the file, and the problem says what is wrong with the file (whySettingsCannotBeRead:) and how to repair it."

	| aFile |
	aFile := self settingsFile.
	aFile exists ifFalse: [ ^ GtLWorkbenchSettings new ].
	^ [ GtLWorkbenchSettings fromReading: aFile read ]
		on: Error
		do: [ :anError | 
			GtLWorkbenchSettings
				unreadable: 'settings.json ' , (self whySettingsCannotBeRead: anError)
						, ': the workbench uses the default settings and never writes over the file; correct or remove '
						, layout settingsFile fullName , ', then disable and enable the workbench' ]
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

{ #category : 'operations' }
GtLWorkbench >> refusalOfWorkbenchOperation: aKindKey [
	"The gate of an operation on the workbench target (GtLWorkbenchPlanner), read again at its admission from the lease file itself."

	^ (self deactivationRefusalOf: aKindKey)
		ifNil: [ self lease refusalReasonAtAdmission ]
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
	environment resetAfterImageStart.
	operationEnvironment
		ifNotNil: [ :anEnvironment | anEnvironment startNewVmSession: self operationVmSession ]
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
	categoriesMutex := Mutex new.
	profiles := OrderedCollection new
]

{ #category : 'settings' }
GtLWorkbench >> setting: aSelector to: aBoolean [
	"Answers why settings.json was not written, or nil; a setting of the list changes as change:to: changes it."

	^ (GtLWorkbenchSettings named: aSelector ifNone: [ nil ])
		ifNil: [ settings perform: aSelector asMutator with: aBoolean.
			self saveSettings ]
		ifNotNil: [ :aSetting | self change: aSetting to: (aSetting type textOf: aBoolean) ]
]

{ #category : 'accessing' }
GtLWorkbench >> settings [
	^ settings
]

{ #category : 'settings' }
GtLWorkbench >> settingsFile [
	^ GtLJsonFile on: layout settingsFile format: GtLWorkbenchSettings jsonFormat
]

{ #category : 'operations' }
GtLWorkbench >> singleFlightOn: anOwnedLock subject: aString [
	"The single flight of a shared artefact of mine, the install of an ACP adapter (GtLAcpAdapter>>#provisionIn:step:): its owner names my lease holder, and a lock of an owner without a pid is stale when that owner no longer holds my lease."

	^ (GtLSingleFlight
		lock: anOwnedLock
		host: environment host
		subject: aString)
		noteOwner: 'holderId' as: self lease holderId;
		judgeOwnersWithoutProcessBy: [ :theOwner | 
			self lease currentHolder
				ifNil: [ true ]
				ifNotNil: [ :aHolder | 
					(aHolder at: 'holderId' ifAbsent: [ nil ])
						~= (theOwner at: 'holderId' ifAbsent: [ nil ]) ] ];
		yourself
]

{ #category : 'beacon' }
GtLWorkbench >> startBeaconObserver [
	"My observer emits my signals and those of my operations; its file takes them and the host calls of my hosts. The launches of agents start and end with launch signals. A change of the settings applies writesBeaconLogs at once."

	| anObserver |
	anObserver := GtLBeaconObserver origin: self.
	anObserver
		accept: environment host;
		accept: self operationEnvironment host;
		signalClass: GtLLaunchSignal forKinds: #(#launchAgent #resumeAgent).
	self operationEnvironment addObserver: anObserver.
	self announcer weak
		when: GtLWorkbenchSettingsChanged
		send: #applyBeaconLogSetting
		to: self.
	^ anObserver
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

{ #category : 'operations' }
GtLWorkbench >> stopAllInFlight [
	"The Stop all that runs now, on the workbench target or beside an operation that holds it, or nil."

	| aRunner |
	aRunner := self operationEnvironment runner.
	{self operationEnvironment workbenchTarget id.
		GtLWorkbenchTarget besideId}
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
	"Stop all must always work: it runs on the workbench target, unless an operation still holds that target after Stop all cancelled it and waited (a Delete unused, a change of a setting, that has not ended); then on the target beside it (GtLWorkbenchTarget class>>#besideTheWorkbenchTargetIn:), journaled in the same root journal."

	self workbenchOperationInFlight
		ifNil: [ ^ self operationEnvironment workbenchTarget ].
	^ self operationEnvironment stopAllTarget
]

{ #category : 'beacon' }
GtLWorkbench >> stopBeaconLog [
	"The file is closed; my observer stays and emits."

	self beaconObserver ifNotNil: [ :anObserver | anObserver stopWriting ]
]

{ #category : 'actions' }
GtLWorkbench >> stopWorkbenchToolsServiceKeepingItsPort [
	workbenchToolsService ifNotNil: [ :aService | aService stopKeepingThePort ]
]

{ #category : 'operations' }
GtLWorkbench >> submitWorkbenchPlan: aPlan [
	"An operation on the workbench target, confirmed by its plan (its digest) and asked by whoever this process says asks (GtLOperationRequester). The root holds the target's journal, which never creates its folder (ensureRootForTheWorkbenchJournal). A plan refused when it was made is refused with its reason."

	self ensureRootForTheWorkbenchJournal.
	^ self operationEnvironment runner
		submit: aPlan
		confirmed: aPlan digest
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
				ifNotNil: [ [ environment host deleteTree: aFile ]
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
				ifFalse: [ [ environment host deleteTree: each ]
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
			anEntry := GtLTrashEntry on: each host: environment host.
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
		ifNil: [ self environment host defaultTerminalApplication ]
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

{ #category : 'operations' }
GtLWorkbench >> waitForTheEndOf: anOperation [
	"For a one-step operation whose caller answers how it ended (change:to:, GtLWorkSession>>#rename:): at most the Stop all timeout."

	(anOperation isRefused or: [ anOperation isEnded ]) ifTrue: [ ^ self ].
	environment waiter
		waitUntil: [ anOperation isEnded ]
		timeout: settings stopAllTimeout
]

{ #category : 'settings' }
GtLWorkbench >> whySettingsCannotBeRead: anError [
	"What is wrong with settings.json, in words: the error of its reading says it only of a JSON object its format refuses."

	| aFile aContents aJson |
	aFile := layout settingsFile.
	aFile isDirectory ifTrue: [ ^ 'is a folder, not a file' ].
	aFile isReadable
		ifFalse: [ ^ 'cannot be read: this account has no permission to read it' ].
	aContents := [ aFile contents ]
			on: Error
			do: [ :aReadError | ^ 'is not UTF-8 text' ].
	aContents trimBoth isEmpty ifTrue: [ ^ 'is empty' ].
	aJson := [ GtLJson read: aContents ]
			on: Error
			do: [ :aParseError | ^ 'is not JSON (' , anError messageText asString , ')' ].
	aJson isDictionary ifFalse: [ ^ 'is not a JSON object' ].
	^ 'cannot be read (' , anError messageText asString , ')'
]

{ #category : 'accessing' }
GtLWorkbench >> workSessionNamed: aString [
	^ self workSessions detect: [ :each | each name = aString ] ifNone: [ nil ]
]

{ #category : 'journal' }
GtLWorkbench >> workSessionNamesIn: aReading [
	"The name of the work session of each operation of a reading of the workbench target's journal, by the id its lines carry: the name a plan journaled for its target (a deleted work session keeps it), else the name of the work session with that id."

	| theNamesById theNames |
	theNamesById := Dictionary new.
	self workSessions do: [ :each | each id ifNotNil: [ :anId | theNamesById at: anId put: each name ] ].
	aReading operations
		do: [ :each | 
			(each plan notNil and: [ each plan request isDictionary ])
				ifTrue: [ (each plan request at: 'workSession' ifAbsent: [ nil ])
						ifNotNil: [ :aName | each journaledTargetIds do: [ :anId | theNamesById at: anId put: aName ] ] ] ].
	theNames := Dictionary new.
	aReading operations
		do: [ :each | 
			each plan
				ifNotNil: [ (each journaledTargetIds reversed
						detect: [ :anId | theNamesById includesKey: anId ]
						ifNone: [ nil ]) ifNotNil: [ :anId | theNames at: each id put: (theNamesById at: anId) ] ] ].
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

{ #category : 'workbench tools' }
GtLWorkbench >> workbenchAgent [
	^ GtLWorkbenchAgent workbench: self
]

{ #category : 'workbench tools' }
GtLWorkbench >> workbenchAgentFolder [
	"A workbench whose root is not on the disk keeps the default folder on the root's file system, under its environment's home: an example that forgets to set the folder never writes into the real home."

	^ settings workbenchAgentFolder
		ifNil: [ (layout hasDefaultWorkbenchAgentFolder
				and: [ layout root fileSystem isDiskFileSystem not ])
				ifTrue: [ layout root fileSystem
						referenceTo: (environment agentHome / 'gt' / 'Claude-workbench') path ]
				ifFalse: [ layout workbenchAgentFolder ] ]
		ifNotNil: [ :aName | layout root fileSystem referenceTo: aName ]
]

{ #category : 'workbench tools' }
GtLWorkbench >> workbenchAgentFolder: aDirectory [
	"Answers why settings.json was not written, or nil."

	settings workbenchAgentFolder: aDirectory fullName.
	^ self saveSettings
]

{ #category : 'accessing' }
GtLWorkbench >> workbenchImageVersion [
	^ GtLInstallationVersion of: environment workbenchImageDirectory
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

{ #category : 'workbench tools' }
GtLWorkbench >> workbenchToolsService [
	^ workbenchToolsService ifNil: [ workbenchToolsService := GtLWorkbenchToolsService workbench: self ]
]
