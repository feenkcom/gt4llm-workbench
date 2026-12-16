"
I am the delete of one work session: guards on fresh state, then the rename of its folder to trash/<name>-<id> (the row leaves the scan at once and a late writer cannot bring the folder back), then the trust and agent folder rules, then the tree delete with links removed as links.
An agent folder another work session uses is never touched. A folder the workbench created goes only when asked (Delete with agent folder); from a user's own folder the last delete removes the files the manifest lists as ours.
"
Class {
	#name : 'GtLWorkSessionDeletion',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'withAgentFolder',
		'trashDirectory',
		'shownLoss'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkSessionDeletion class >> workSession: aWorkSession withAgentFolder: aBoolean [
	^ self new setWorkSession: aWorkSession withAgentFolder: aBoolean
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> addFinishStepsTo: anOperation [
	"The steps after the commit point (the rename): the trash sweep runs them again for a delete that was interrupted."

	(anOperation addStep: 'Remove trust' do: [ :aStep | self removeTrust: aStep ])
		intent: self trustIntent.
	(anOperation
		addStep: 'Agent folder'
		do: [ :aStep | self cleanAgentFolder: aStep ]) intent: self agentFolderIntent.
	(anOperation
		addStep: 'Delete the trashed folder'
		do: [ :aStep | self deleteTrash: aStep ])
		intent: 'deletes the session folder from the trash'
]

{ #category : 'building' }
GtLWorkSessionDeletion >> addStepsTo: anOperation [
	| aMove |
	shownLoss := self shownLostWork.
	(anOperation addStep: 'Check guards' do: [ :aStep | self checkGuards: aStep ])
		beGuard: 'refuses unless it is a session folder, no image or agent run of it is alive, no other work session keeps or links anything inside it and no work appeared that this plan does not show; nothing is moved yet'.
	aMove := (anOperation
			addStep: 'Move the folder to trash'
			do: [ :aStep | self moveToTrash: aStep ])
			beCommitPoint: (shownLoss
					ifEmpty: [ '' ]
					ifNotEmpty: [ 'loses work that exists nowhere else: ' , ('; ' join: shownLoss) , '; ' ])
					, 'the work session is gone from here on: its journal closes, the steps after it only clean up'.
	shownLoss ifNotEmpty: [ aMove beLosingWork ].
	self addFinishStepsTo: anOperation.
	anOperation
		addEndAction: [ :anEndedOperation | 
			self markTrashInterrupted.
			workSession workbench refreshContinuableConversations ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> agentFolderIntent [
	"What this kind will do for this folder, decided as cleanAgentFolder: decides it."

	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ 'nothing: the work session has no agent folder' ].
	(workSession directory contains: aFolder directory)
		ifTrue: [ ^ 'nothing more: the agent folder is inside the session folder and goes with it' ].
	self otherUsersOfAgentFolder
		ifNotEmpty: [ :theOthers | 
			^ 'keeps the agent folder ' , aFolder directory fullName , ': '
				, theOthers first name , ' uses it'
				, workSession spec agentKind mcpDelivery releaseIntent ].
	aFolder isCreatedByWorkbench
		ifFalse: [ ^ 'keeps the user''s folder ' , aFolder directory fullName
				, ' and removes only what the workbench wrote into it' ].
	^ withAgentFolder
		ifTrue: [ 'deletes the agent folder ' , aFolder directory fullName
				, ' with its transcripts and its configuration backups' ]
		ifFalse: [ 'keeps the agent folder ' , aFolder directory fullName
				, ' and its configuration backups (Delete with agent folder removes them)' ]
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> changesAppliedInTheManager [
	^ workSession operations reversed
		detect: [ :each | each kindKey = #applyGatheredChanges and: [ each isDone and: [ each result notNil ] ] ]
		ifFound: [ :anOperation | anOperation result appliedCount ]
		ifNone: [ 0 ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> checkGuards: aStep [
	"On fresh state: the folder is a session folder, no VM of this work session is alive (nor any VM of an installation the delete removes; another work session's VM on a shared installation does not block), no agent run is alive, no other work session keeps its agent folder inside this folder or links into it, and the work that would be lost is the work the plan showed. The agent folder's manifest and the trust it records are read here, before the folder may move: after the rename only steps that cannot fail on a read remain."

	| aDirectory |
	aDirectory := workSession directory.
	(aDirectory notNil
		and: [ aDirectory parent = self layout sessionsDirectory
				and: [ (self layout isLink: aDirectory) not ] ])
		ifFalse: [ self error: 'not a session directory: ' , aDirectory printString ].
	self liveClaimsAgainstDeletion
		ifNotEmpty: [ :theClaims | self error: 'the image process is alive: ' , theClaims first value printString ].
	workSession isAgentRunAlive ifTrue: [ self error: 'the agent run is alive' ].
	(workSession workbench workSessions
		detect: [ :each | 
			each ~~ workSession
				and: [ each agentFolder notNil
						and: [ aDirectory contains: each agentFolder directory ] ] ]
		ifNone: [ nil ])
		ifNotNil: [ :anOther | self error: 'the agent folder of ' , anOther name , ' lies inside this folder' ].
	(workSession workSessionsLinkingInto: aDirectory)
		ifNotEmpty: [ :theOthers | 
			self
				error: theOthers first name
						, ' links into this folder: delete it first, or copy it again without links' ].
	(self lostWork reject: [ :each | shownLoss includes: each ])
		ifNotEmpty: [ :theNew | 
			self
				error: 'it would lose work that the plan did not show: ' , theNew first
						, '; show the plan again' ].
	workSession agentFolder
		ifNotNil: [ :aFolder | 
			aFolder
				rereadManifest;
				manifest.
			aFolder trustAddedByWorkbench ].
	aStep message: 'guards hold'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> cleanAgentFolder: aStep [
	| aFolder aDeletion |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ aStep message: 'no agent folder' ].
	(workSession directory contains: aFolder directory)
		ifTrue: [ ^ aStep message: 'inside the session folder: it goes with it' ].
	self otherUsersOfAgentFolder
		ifNotEmpty: [ :theOthers | 
			^ aStep
				message: 'kept: ' , theOthers first name , ' uses the folder'
						, (self releaseSharedAgentFolder: aFolder)
						, (self releaseImageRecordsIn: aFolder) ].
	aFolder isCreatedByWorkbench
		ifFalse: [ ^ aStep
				message: 'kept the user''s folder; removed what the workbench wrote: '
						, (', ' join: (aFolder removeWorkbenchFilesFor: workSession)) ].
	withAgentFolder
		ifFalse: [ ^ aStep
				message: 'kept with its configuration backups: Delete with agent folder removes them' ].
	aDeletion := GtLSafeDeletion new.
	aDeletion deleteTree: aFolder directory.
	aDeletion deleteTree: aFolder backupsDirectory.
	aStep message: aDeletion count printString , ' entries deleted'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> deleteTrash: aStep [
	"The monitor's measurements of the work session go with it."

	| aDeletion |
	aDeletion := GtLSafeDeletion new.
	aDeletion deleteTree: trashDirectory.
	aDeletion
		deleteTree: (workSession workbench monitor measurementsDirectoryOf: workSession).
	aStep
		message: aDeletion count printString , ' entries deleted, ' , aDeletion links printString
				, ' links removed as links'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> finishFrom: aTrashDirectory [
	"Answers the summary of the finish steps; signals when one fails, so the entry stays and the sweep names it."

	| anOperation |
	trashDirectory := aTrashDirectory.
	workSession beDeletedBy: self.
	anOperation := GtLWorkSessionOperation
			kindKey: #delete
			workSession: workSession
			builder: [ :anOperationToBuild | self addFinishStepsTo: anOperationToBuild ].
	anOperation run.
	anOperation isDone ifFalse: [ self error: anOperation summary ].
	^ '; ' join: (anOperation steps collect: [ :each | each message asString ])
]

{ #category : 'private' }
GtLWorkSessionDeletion >> imagesRunningInsideTheFolder [
	"The image files in the session folder and its direct subfolders, each asked from the OS."

	| theImageFiles theClaims aDirectory |
	aDirectory := workSession directory.
	theClaims := OrderedCollection new.
	(aDirectory isNil or: [ aDirectory isDirectory not ]) ifTrue: [ ^ theClaims ].
	theImageFiles := (aDirectory filesMatching: '*.image') asOrderedCollection.
	aDirectory directories
		do: [ :each | theImageFiles addAll: (each filesMatching: '*.image') ].
	theImageFiles
		do: [ :anImageFile | 
			(workSession environment processRunner imageProcessesNaming: anImageFile)
				do: [ :anIdentity | 
					theClaims
						add: ('a VM running ' , (anImageFile relativeTo: aDirectory) pathString)
								-> anIdentity ] ].
	^ theClaims
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> journalDeletionBy: aStep [
	| anOperation aLastOutcome |
	anOperation := aStep operation.
	aLastOutcome := workSession operations reversed
			detect: [ :each | each isEnded ]
			ifFound: [ :each | each summary ]
			ifNone: [ 'none' ].
	workSession workbench journal
		append: (OrderedDictionary new
				at: 'event' put: 'workSessionDeleted';
				at: 'operation' put: (anOperation ifNotNil: [ anOperation id ]);
				at: 'kind' put: 'delete';
				at: 'workSession' put: workSession id;
				at: 'name' put: workSession name;
				at: 'title' put: workSession title;
				at: 'lastOutcome' put: aLastOutcome;
				at: 'requestedBy'
					put: (anOperation ifNil: [ '?' ] ifNotNil: [ anOperation requestedBy ]);
				at: 'summary'
					put: 'deleted, asked by '
							, (anOperation ifNil: [ '?' ] ifNotNil: [ anOperation requestedBy asString ])
							, '; its last operation: ' , aLastOutcome;
				yourself)
]

{ #category : 'accessing' }
GtLWorkSessionDeletion >> layout [
	^ workSession workbench layout
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> liveClaimsAgainstDeletion [
	"A row without an installation record has nothing recorded to check: then every image file the folder holds is asked from the OS, so a VM started by hand in an old folder still refuses the delete."

	| anInstallation theClaims |
	theClaims := workSession imageController myLiveClaims.
	anInstallation := workSession installation.
	(anInstallation notNil
		and: [ anInstallation directory notNil
				and: [ workSession directory contains: anInstallation directory ] ])
		ifTrue: [ theClaims
				addAll: (anInstallation liveClaimsWith: workSession environment processRunner) ].
	(anInstallation isNil or: [ anInstallation directory isNil ])
		ifTrue: [ theClaims addAll: self imagesRunningInsideTheFolder ].
	^ theClaims
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> lostWork [
	"Work that exists nowhere else and leaves with the folder: git work in the repositories of an installation inside the folder, and own Epicea changes that no Apply brought into the manager."

	| theLost anInstallation |
	theLost := OrderedCollection new.
	anInstallation := workSession installation.
	(anInstallation notNil
		and: [ anInstallation directory notNil
				and: [ workSession directory contains: anInstallation directory ] ])
		ifTrue: [ theLost
				addAll: ((GtLRepositoryWork runner: workSession environment processRunner)
						lostWorkIn: anInstallation directory) ].
	self unappliedChangesText ifNotNil: [ :aText | theLost add: aText ].
	^ theLost asArray
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> markTrashInterrupted [
	(trashDirectory notNil and: [ trashDirectory exists ])
		ifTrue: [ (GtLTrashEntry on: trashDirectory) markInterrupted ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> moveToTrash: aStep [
	"Under the work session's mutex: a writer that waited for it finds the work session deleted and writes nothing. The trash marker is written first: whoever finds the folder in trash knows how to finish the delete."

	| aDirectory anEntry |
	aDirectory := workSession directory.
	trashDirectory := self layout trashDirectory ensureCreateDirectory
			/ (aDirectory basename , '-' , workSession id asString).
	trashDirectory exists
		ifTrue: [ trashDirectory := trashDirectory parent
					/ (trashDirectory basename , '-' , UUID new asString36) ].
	anEntry := GtLTrashEntry on: aDirectory.
	anEntry markFor: workSession workbench withAgentFolder: withAgentFolder.
	workSession
		critical: [ [ aDirectory fileSystem rename: aDirectory to: trashDirectory ]
				on: Error
				do: [ :anError | 
					anEntry unmark.
					trashDirectory := nil.
					anError pass ].
			workSession beDeletedBy: self.
			workSession workbench removeWorkSession: workSession ].
	self journalDeletionBy: aStep.
	aStep record changedFile: aDirectory by: #movedToTrash.
	aStep message: aDirectory basename , ' moved to ' , trashDirectory fullName
]

{ #category : 'accessing' }
GtLWorkSessionDeletion >> otherUsersOfAgentFolder [
	^ workSession otherWorkSessionsUsingAgentFolder
]

{ #category : 'printing' }
GtLWorkSessionDeletion >> printOn: aStream [
	aStream
		nextPutAll: 'Deletion of ';
		nextPutAll: workSession name;
		nextPutAll: (withAgentFolder ifTrue: [ ' with its agent folder' ] ifFalse: [ '' ])
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> releaseImageRecordsIn: anAgentFolder [
	"What this work session's session image alone wrote into a folder another work session keeps goes when nobody changed it, and its records with it; a failure keeps it and says why."

	^ [ (anAgentFolder releaseImageRecordsOf: workSession name)
		ifEmpty: [ '' ]
		ifNotEmpty: [ :theTouched | '; removed what its session image wrote: ' , (', ' join: theTouched) ] ]
		on: Error
		do: [ :anError | '; kept what its session image wrote (' , anError messageText , ')' ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> releaseSharedAgentFolder: anAgentFolder [
	"What this work session alone wrote into a folder that another one keeps, the servers of the folder MCP delivery, goes; a failure keeps it and says why."

	^ [ (workSession spec agentKind mcpDelivery releaseAgentFolderOf: workSession)
		ifEmpty: [ '' ]
		ifNotEmpty: [ :aMessage | '; ' , aMessage ] ]
		on: Error
		do: [ :anError | '; kept its MCP servers in the folder (' , anError messageText , ')' ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> removeTrust: aStep [
	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ aStep message: 'no agent folder' ].
	self otherUsersOfAgentFolder
		ifNotEmpty: [ :theOthers | ^ aStep message: 'kept: ' , theOthers first name , ' uses the folder' ].
	aFolder trustAddedByWorkbench
		ifFalse: [ ^ aStep message: 'kept: the workbench did not add it' ].
	aStep
		message: (workSession spec agentKind untrust: aFolder directory in: workSession)
]

{ #category : 'initialization' }
GtLWorkSessionDeletion >> setWorkSession: aWorkSession withAgentFolder: aBoolean [
	workSession := aWorkSession.
	withAgentFolder := aBoolean
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> shownLostWork [
	"For the plan and for callers that cannot confirm: a check that fails is shown as work that cannot be checked; the guard checks again and refuses on the failure."

	^ [ self lostWork ]
		on: Error
		do: [ :anError | {'work that cannot be checked now: ' , anError messageText asString} ]
]

{ #category : 'accessing' }
GtLWorkSessionDeletion >> trashDirectory [
	^ trashDirectory
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> trustIntent [
	"What Remove trust will do for this folder, decided as removeTrust: decides it."

	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ 'nothing: the work session has no agent folder' ].
	self otherUsersOfAgentFolder
		ifNotEmpty: [ :theOthers | ^ 'keeps the trust entry: ' , theOthers first name , ' uses the folder' ].
	^ aFolder trustAddedByWorkbench
		ifTrue: [ 'removes the trust entry the workbench added for '
				, aFolder directory fullName ]
		ifFalse: [ 'keeps the trust entry: the workbench did not add it' ]
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> unappliedChangesText [
	"Only changes an Apply brought into the manager left the folder: the gathered file lies inside it and goes with it. An Apply restored from the journal keeps no report, so it counts as nothing applied. A row without an installation record has no Epicea stores to read."

	| aStores aCount aGathered anApplied aLost |
	(workSession installation isNil
		or: [ workSession installation directory isNil ]) ifTrue: [ ^ nil ].
	aStores := GtLWorkSessionEpiceaStores of: workSession.
	aStores baselines ifEmpty: [ ^ nil ].
	aCount := [ aStores entries size ]
			on: Error
			do: [ :anError | 
				^ 'own Epicea changes that cannot be read now (' , anError messageText asString
					, ')' ].
	aGathered := [ (GtLEpiceaExchange workSession: workSession) gatheredFile
			entries size ] on: Error do: [ :anError | 0 ].
	anApplied := self changesAppliedInTheManager.
	aLost := aCount - anApplied.
	aLost > 0 ifFalse: [ ^ nil ].
	^ aLost printString , ' own Epicea change' , (aLost = 1 ifTrue: [ '' ] ifFalse: [ 's' ])
		, (aGathered > anApplied
				ifTrue: [ ' never applied in the manager (the last Gather is inside this folder)' ]
				ifFalse: [ ' never gathered' ])
]
