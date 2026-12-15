"
I am Refresh configuration of a work session's agent folder: I render its configuration parts again and compare every workbench-owned file with what the folder holds. A stale file (owned, unchanged by the user, different now) is backed up into the session folder and rewritten; a file the user edited or owns is never touched. Keys of the Claude settings files that the user removed after the workbench wrote them are written again, unless the folder sets them itself. My plan has one step per file to write, whose intent is its diff, and one for those keys.
"
Class {
	#name : 'GtLAgentFolderRefresh',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'files',
		'backupDirectory',
		'imageRows',
		'plan'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFolderRefresh class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> addImageStepTo: anOperation [
	"A running image writes again with its own code, after a dry run whose rows are the intent, from the descriptor with the instructions page read again; a stopped one writes at its next start."

	self isImageRunning
		ifFalse: [ ^ (anOperation
				addStep: 'Rewrite in the session image'
				do: [ :aStep | aStep message: 'the session image writes it at its next start' ])
				intent: 'the session image is not running: it writes the agent configuration at its next start, without writing again the keys and list elements the user removed' ].
	workSession writeResolvedConfigurationParts.
	(anOperation
		addStep: 'Rewrite in the session image'
		do: [ :aStep | aStep message: (self summaryOf: (self imageRowsDryRun: false)) ])
		intent: 'the session image writes its configuration again, also the keys and list elements the user removed since it wrote them: '
				, ([ self summaryOf: self imageRows ]
						on: Error
						do: [ :anError | 'the session image could not say what it would write: ' , anError messageText ])
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> addKeysStepOf: theRows to: anOperation [
	(anOperation
		addStep: 'Update the Claude settings keys'
		do: [ :aStep | 
			self agentFolder updateManifest: [ self plan applyKeys ].
			aStep
				message: 'updated ' , (', ' join: (theRows collect: [ :each | each keyText ])) ])
		intent: 'writes the keys the configuration gives now, writes again the keys and list elements the user removed after the workbench wrote them, and removes those the folder now sets itself in another file: '
				, (', '
						join: (theRows
								collect: [ :each | (each path substrings: '/') last , ': ' , each keyText ]))
				, '; values the folder sets itself stay'
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> addManagerStepsTo: anOperation [
	(self filesToWrite isEmpty and: [ self keyRowsToWrite isEmpty ])
		ifTrue: [ ^ (anOperation
				addStep: 'Nothing is stale'
				do: [ :aStep | aStep message: self keptText ]) intent: self keptText ].
	self filesToWrite do: [ :each | self addWriteStepOf: each to: anOperation ].
	self keyRowsToWrite
		ifNotEmpty: [ :theRows | self addKeysStepOf: theRows to: anOperation ].
	(anOperation
		addStep: 'Save the manifest'
		do: [ :aStep | self agentFolder saveManifest ])
		intent: 'records the new digests; kept: ' , self keptText
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> addStepsTo: anOperation [
	"The manager refreshes what it writes, as the work session's writer says (GtLAgentConfigurationSource); a startup step that writes the agent configuration in the session image is asked to write it again there."

	workSession spec agentConfigurationSource
		addRefreshStepsTo: anOperation
		of: self.
	workSession spec hasAgentConfigurationSteps
		ifTrue: [ self addImageStepTo: anOperation ]
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> addWriteStepOf: aFileRefresh to: anOperation [
	(anOperation
		addStep: (aFileRefresh row decision = #remove
				ifTrue: [ 'Remove ' ]
				ifFalse: [ 'Update ' ]) , aFileRefresh path
		do: [ :aStep | 
			self backUp: aFileRefresh.
			self agentFolder updateManifest: [ self plan applyFileRow: aFileRefresh row ].
			aStep
				message: 'backed up into ' , self backupDirectory fullName , '; manifest saved' ])
		intent: aFileRefresh state , ': ' , aFileRefresh diffSummary
				, '; the manifest records the new digest in this step'
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> agentFolder [
	^ workSession agentFolder
]

{ #category : 'steps' }
GtLAgentFolderRefresh >> backUp: aFileRefresh [
	aFileRefresh current ifNil: [ ^ self ].
	(GtLAtomicFile on: (self backupDirectory resolveString: aFileRefresh path))
		write: aFileRefresh current
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> backupDirectory [
	^ backupDirectory
		ifNil: [ backupDirectory := self agentFolder backupsDirectory
					/ ('configuration-' , workSession now asUnixTime printString) ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> desiredContents [
	"The files the configuration writes now, by relative path."

	^ (self plan fileContributions
		collect: [ :each | each path -> each contents withUnixLineEndings ])
		asOrderedDictionary
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> files [
	^ files
		ifNil: [ files := self plan fileRows
					collect: [ :each | GtLAgentFileRefresh row: each in: self agentFolder ] ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> filesToWrite [
	^ self files select: [ :each | each needsWriting ]
]

{ #category : 'views' }
GtLAgentFolderRefresh >> gtFilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Files';
		priority: 10;
		question: 'Which workbench-owned files of the agent folder are stale, and what would the refresh change in each?';
		items: [ self files ];
		column: 'File' text: [ :each | each path ];
		column: 'State'
			text: [ :each | each state ]
			width: 120;
		column: 'Change'
			text: [ :each | each needsWriting ifTrue: [ ' ' join: each diffText lines ] ifFalse: [ '' ] ]
]

{ #category : 'views' }
GtLAgentFolderRefresh >> gtImageRowsFor: aView [
	<gtView>
	workSession spec hasAgentConfigurationSteps ifFalse: [ ^ aView empty ].
	^ (GtLAgentConfigurationRow
		listIn: aView
		title: 'Session image'
		question: 'What would the running session image write into the agent folder if it wrote its configuration again now, and why?'
		rows: [ self isImageRunning ifTrue: [ self imageRows ] ifFalse: [ #() ] ])
		priority: 20
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> imageRows [
	"What the running session image would write, from its dry run (GtLStartupRun>>rewriteAgentConfigurationDryRun:)."

	^ imageRows ifNil: [ imageRows := self imageRowsDryRun: true ]
]

{ #category : 'private' }
GtLAgentFolderRefresh >> imageRowsDryRun: aBoolean [
	| aResult |
	aResult := workSession controlChannel
			evaluate: (GtLStartupRun sourceToRewriteAgentConfigurationDryRun: aBoolean).
	aResult isSuccess
		ifFalse: [ ^ self
				error: 'the session image did not plan its agent configuration: ' , aResult errorText ].
	^ (GtLAtomicFile jsonFromString: aResult value)
		collect: [ :each | GtLAgentConfigurationRow fromDictionary: each ]
]

{ #category : 'testing' }
GtLAgentFolderRefresh >> isImageRunning [
	^ workSession status state isRunning and: [ workSession controlChannel notNil ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> keptText [
	^ (self files reject: [ :each | each needsWriting ])
		ifEmpty: [ 'nothing' ]
		ifNotEmpty: [ :theKept | ', ' join: (theKept collect: [ :each | each printString ]) ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> keyRowsToWrite [
	^ self plan keyRows select: [ :each | each changesTheFolder ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> plan [
	"What the manager writes now: the plan of Create (GtLWorkSession>>managerConfigurationPlanIn:parts:) on the folder as it is, with the configuration parts read again (an instructions page's edits reach the folder) and the keys and list elements the user removed written again."

	^ plan
		ifNil: [ self agentFolder rereadManifest.
			plan := (workSession
					managerConfigurationPlanIn: self agentFolder
					parts: self resolvedParts)
					beRestoringRemoved;
					yourself ]
]

{ #category : 'accessing' }
GtLAgentFolderRefresh >> resolvedParts [
	^ (workSession spec configurationParts
		collect: [ :each | each resolvedIn: workSession workbench lepiterDatabase ])
		asArray
]

{ #category : 'initialization' }
GtLAgentFolderRefresh >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'private' }
GtLAgentFolderRefresh >> summaryOf: theRows [
	^ (theRows select: [ :each | each changesTheFolder ])
		ifEmpty: [ 'the session image''s files and keys are as its writer wants them' ]
		ifNotEmpty: [ :theChanges | '; ' join: (theChanges collect: [ :each | each text ]) ]
]
