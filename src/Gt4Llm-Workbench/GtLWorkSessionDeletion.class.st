"
I am the Delete of one work session: the rules and the texts that the steps of its plan act through.

{{gtClass:GtLDeletePlanner}} and {{gtClass:GtLDeleteWithAgentFolderPlanner}} plan a Delete as typed actions ({{gtClass:GtLDeletionAction}} and its subclasses), and every step asks me, so that what a plan says it will do and what its steps do are decided in one place:
- the guard ({{gtMethod:GtLWorkSessionDeletion>>#checkGuardsShowing:step:}}) checks fresh state (read when the step runs, not the monitor's latest probe; see {{gtClass:GtLWorkSession}}): a session folder, no image or agent run of it alive, no other work session keeping or linking anything inside it, and no lost work that the plan did not show;
- the lost work, what exists nowhere else (uncommitted git work of an installation inside the folder, the image's own Epicea changes), is read once, when the plan is made ({{gtMethod:GtLWorkSessionDeletion>>#shownLostWork}}), never in the monitor's probe;
- the commit point writes the trash marker ({{gtClass:GtLTrashEntry}}), then, under the work session's mutex, renames the folder into the root's `trash/` and removes the row, so a writer that waited for the mutex writes nothing ({{gtMethod:GtLWorkSessionDeletion>>#move:toTrash:step:}});
- then the trust entry, removed only from a trust file the workbench added it to once no other work session on the folder keeps its trust there ({{gtMethod:GtLWorkSessionDeletion>>#otherUsersOfTrustFile}}), and the agent folder ({{gtMethod:GtLWorkSessionDeletion>>#cleanAgentFolder:}}): a folder another work session uses is kept; a folder under agents-shared is never deleted, whichever choice reached it, and a work session that stays on the folder is named as the one that configured it when this one did ({{gtMethod:GtLWorkSessionDeletion>>#passConfigurationOwnerIn:to:}}), and the last work session of a shared folder removes what its agent image alone wrote, the folder's configuration owner and a .claude or .codex folder left empty ({{gtMethod:GtLWorkSessionDeletion>>#keepsTheSharedFolder}}); a user's own folder is kept and loses only what the workbench wrote into it; a folder the workbench created goes only with Delete with agent folder; one inside the session folder goes with it.

The trash sweep finishes a Delete cut after its commit point with the same finish steps ({{gtMethod:GtLWorkSessionDeletion>>#finishFrom:}}).
"
Class {
	#name : 'GtLWorkSessionDeletion',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'withAgentFolder',
		'trashDirectory'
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
				, theOthers first titleAndName , ' uses it'
				, workSession spec agentKind mcpDelivery releaseIntent , '; '
				, self conversationsIntent ].
	self keepsTheSharedFolder
		ifTrue: [ ^ 'keeps the shared agent folder ' , aFolder directory fullName
				, ' for the next work session that shares it, which configures it again; removes what this work session''s agent image alone wrote there and nobody changed'
				, workSession spec agentKind mcpDelivery releaseIntent , '; '
				, self conversationsIntent ].
	aFolder isCreatedByWorkbench
		ifFalse: [ ^ 'keeps the user''s folder ' , aFolder directory fullName
				, ' and removes only what the workbench wrote into it' ].
	^ withAgentFolder
		ifTrue: [ 'deletes the agent folder ' , aFolder directory fullName
				, ' and its configuration backups; ' , self conversationsIntent ]
		ifFalse: [ 'keeps the agent folder ' , aFolder directory fullName
				, ' and its configuration backups (Delete with agent folder removes them); '
				, self conversationsIntent ]
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> checkGuardsShowing: theShownLostWork step: aContext [
	"On fresh state: the folder is a session folder, no VM of this work session is alive (nor any VM of an installation the delete removes; another work session's VM on a shared installation does not block), no agent run is alive, no other work session keeps its agent folder inside this folder or links into it, and the work that would be lost is the work the plan showed (theShownLostWork). The agent folder's manifest and the trust it records are read here, before the folder may move: after the move only steps that cannot fail on a read remain."

	| aDirectory |
	aDirectory := workSession directory.
	(aDirectory notNil
		and: [ aDirectory parent = self layout sessionsDirectory
				and: [ (self layout isLink: aDirectory) not ] ])
		ifFalse: [ self error: 'not a session directory: ' , aDirectory printString ].
	self liveClaimsAgainstDeletion
		ifNotEmpty: [ :theClaims | self error: 'the image process is alive: ' , theClaims first value printString ].
	workSession agent isRunAlive ifTrue: [ self error: 'the agent run is alive' ].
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
	(self lostWork reject: [ :each | theShownLostWork includes: each ])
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
	aContext message: 'guards hold'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> cleanAgentFolder: aContext [
	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ aContext message: 'no agent folder' ].
	(workSession directory contains: aFolder directory)
		ifTrue: [ ^ aContext message: 'inside the session folder: it goes with it' ].
	self otherUsersOfAgentFolder
		ifNotEmpty: [ :theOthers | 
			^ aContext
				message: 'kept: ' , theOthers first titleAndName , ' uses the folder'
						, (self releaseSharedAgentFolder: aFolder)
						, (self releaseImageRecordsIn: aFolder)
						, (self passConfigurationOwnerIn: aFolder to: theOthers first) ].
	self keepsTheSharedFolder
		ifTrue: [ | aMessage |
			aMessage := 'kept the shared folder for the next work session, which configures it again'
					, (self releaseSharedAgentFolder: aFolder)
					, (self releaseImageRecordsIn: aFolder).
			aFolder forgetConfigurationOwner.
			(aFolder removeEmptyAgentDirectoriesFor: workSession)
				ifNotEmpty: [ :theNames | aMessage := aMessage , '; removed the empty ' , (' and ' join: theNames) ].
			^ aContext message: aMessage ].
	aFolder isCreatedByWorkbench
		ifFalse: [ ^ aContext
				message: 'kept the user''s folder; removed what the workbench wrote: '
						, (', ' join: (aFolder removeWorkbenchFilesFor: workSession)) ].
	withAgentFolder
		ifFalse: [ ^ aContext
				message: 'kept with its configuration backups: Delete with agent folder removes them' ].
	aContext
		message: ((aContext host deleteTree: aFolder directory) count
				+ (aContext host deleteTree: aFolder backupsDirectory) count) printString
				, ' entries deleted'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> conversationsIntent [
	"What no Delete touches: the conversations stay in the agent's own place (GtLAgentKind>>#agentDataPlaceFor:in:), as does Claude Code's default memory of the folder."

	| aKind aPlace |
	aKind := workSession spec agentKind.
	aPlace := [ aKind agentDataPlaceFor: workSession spec in: workSession workbench ]
			on: Error
			do: [ :anError | anError return: nil ].
	^ 'the conversations stay in ' , aKind transcriptsPlaceText
		, (aPlace ifNil: [ '' ] ifNotNil: [ ' ' , aPlace fullName ])
		, ((aKind claudeAgentKind notNil and: [ aKind settings memory isClaudesDefault ])
				ifTrue: [ ', with Claude Code''s memory of the folder' ]
				ifFalse: [ '' ])
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> deleteMeasurementsIn: aContext [
	"The monitor's measurements of the work session, which go with its folder."

	^ aContext host
		deleteTree: (workSession workbench monitor measurementsDirectoryOf: workSession)
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> finishFrom: aTrashDirectory [
	"The finish steps of a Delete cut after its commit point, on the work session read back from the descriptor that moved with the folder. Answers their summary; signals when one fails, so the entry stays and the sweep names it."

	| anOperation |
	trashDirectory := aTrashDirectory.
	workSession beDeletedBy: self.
	anOperation := GtLWorkSessionOperation
			kindKey: (withAgentFolder
					ifTrue: [ #deleteWithAgentFolder ]
					ifFalse: [ #delete ])
			workSession: workSession
			planner: (GtLDeleteFinishPlanner
					withAgentFolder: withAgentFolder
					trashed: (workSession workbench locationOf: aTrashDirectory))
			arguments: nil.
	anOperation prepareToSubmit ifNotNil: [ :aProblem | ^ self error: aProblem ].
	anOperation run.
	anOperation isDone ifFalse: [ self error: anOperation summary ].
	^ '; ' join: (anOperation steps collect: [ :each | each message asString ])
]

{ #category : 'views' }
GtLWorkSessionDeletion >> gtDeletionFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Deletion';
		priority: 5;
		question: 'Which work session does this Delete remove, with or without its agent folder, what work would it lose, and who else uses the agent folder?';
		items: [ {'Work session' -> workSession.
				'With the agent folder' -> withAgentFolder.
				'Trash folder' -> trashDirectory.
				'Work it loses' -> self shownLostWork.
				'Other users of the agent folder' -> self otherUsersOfAgentFolder} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 200;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> guardIntent [
	^ 'refuses unless it is a session folder, no image or agent run of it is alive, no other work session keeps or links anything inside it and no work appeared that this plan does not show; nothing is moved yet'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> hasMeasurements [
	^ (workSession workbench monitor measurementsDirectoryOf: workSession) exists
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
			(workSession system host processes imageProcessesNaming: anImageFile)
				do: [ :anIdentity | 
					theClaims
						add: ('a VM running ' , (anImageFile relativeTo: aDirectory) pathString)
								-> anIdentity ] ].
	^ theClaims
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> keepBeaconFilesIn: aTrashedFolder [
	workSession workbench beaconLog
		keepFilesInFolder: aTrashedFolder
		named: workSession name asString
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> keepsTheSharedFolder [
	"A shared agent folder outlives its work sessions, also the last one and also with Delete with agent folder, with the trust the workbench added: a folder of <root>/agents-shared, whichever agent folder choice reached it (GtLWorkbenchLayout>>#isInSharedAgentsDirectory:). The next work session that shares it continues with what Claude Code keeps of it by its path, its default memory and the project of its transcripts, and with a CLAUDE.md kept by hand. The last one removes what its agent image alone wrote and nobody changed, and the folder's configuration owner, so that the next one configures it again."

	^ workSession agentFolderPolicy isShared
		or: [ workSession agentFolder notNil
				and: [ self layout isInSharedAgentsDirectory: workSession agentFolder directory ] ]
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
				addAll: (anInstallation liveClaimsWith: workSession system host processes) ].
	(anInstallation isNil or: [ anInstallation directory isNil ])
		ifTrue: [ theClaims addAll: self imagesRunningInsideTheFolder ].
	^ theClaims
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> lostWork [
	"Work that exists nowhere else and leaves with the folder: git work in the repositories of an installation inside the folder, and the image's own Epicea changes."

	| theLost anInstallation |
	theLost := OrderedCollection new.
	anInstallation := workSession installation.
	(anInstallation notNil
		and: [ anInstallation directory notNil
				and: [ workSession directory contains: anInstallation directory ] ])
		ifTrue: [ theLost
				addAll: ((GtLRepositoryWork processes: workSession system host processes)
						lostWorkIn: anInstallation directory) ].
	self ownChangesText ifNotNil: [ :aText | theLost add: aText ].
	^ theLost asArray
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> markTrashInterrupted [
	(trashDirectory notNil and: [ trashDirectory exists ])
		ifTrue: [ (GtLTrashEntry on: trashDirectory host: workSession system host)
				markInterrupted ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> move: aDirectory toTrash: aTrashedDirectory step: aContext [
	"Under the work session's mutex: a writer that waited for it finds the work session deleted and writes nothing. The trash marker is written first: whoever finds the folder in trash knows how to finish the delete. When the operation ends, however it ends, a trash entry still there is marked interrupted, so the trash sweep finishes it, and the conversations that can be continued are read again."

	| anEntry |
	trashDirectory := aTrashedDirectory.
	aContext
		addEndAction: [ :anEndedOperation | 
			self markTrashInterrupted.
			workSession workbench refreshContinuableConversations ].
	anEntry := GtLTrashEntry on: aDirectory host: aContext host.
	anEntry markFor: workSession workbench withAgentFolder: withAgentFolder.
	workSession
		critical: [ [ aContext host rename: aDirectory to: aTrashedDirectory ]
				on: Error
				do: [ :anError | 
					anEntry unmark.
					trashDirectory := nil.
					anError pass ].
			workSession beDeletedBy: self.
			workSession workbench removeWorkSession: workSession ].
	aContext stepTrace changedFile: aDirectory by: #movedToTrash
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> moveIntentLosing: theLostWork [
	^ (theLostWork
		ifEmpty: [ '' ]
		ifNotEmpty: [ 'loses work that exists nowhere else: ' , ('; ' join: theLostWork) , '; ' ])
		, 'the work session is gone from here on: its journal is never written again, the steps after it only clean up'
]

{ #category : 'accessing' }
GtLWorkSessionDeletion >> otherUsersOfAgentFolder [
	^ workSession otherWorkSessionsUsingAgentFolder
]

{ #category : 'accessing' }
GtLWorkSessionDeletion >> otherUsersOfTrustFile [
	"The other work sessions on my agent folder whose agent keeps its trust in my trust file: while one remains, the trust entry stays for it."

	| aFile |
	aFile := self trustFile.
	^ self otherUsersOfAgentFolder
		select: [ :each | 
			each spec agentKind notNil
				and: [ ([ each spec agentKind trustFileIn: each ] on: Error do: [ :anError | nil ])
						= aFile ] ]
]

{ #category : 'guards' }
GtLWorkSessionDeletion >> ownChangesText [
	"A row without an installation record has no Epicea stores to read."

	| aStores aCount |
	(workSession installation isNil
		or: [ workSession installation directory isNil ]) ifTrue: [ ^ nil ].
	aStores := GtLWorkSessionEpiceaStores of: workSession.
	aStores baselines ifEmpty: [ ^ nil ].
	aCount := [ aStores entries size ]
			on: Error
			do: [ :anError | 
				^ 'own Epicea changes that cannot be read now (' , anError messageText asString
					, ')' ].
	aCount > 0 ifFalse: [ ^ nil ].
	^ aCount printString , ' own Epicea change'
		, (aCount = 1 ifTrue: [ '' ] ifFalse: [ 's' ])
		, ' (kept only in this image''s Epicea stores)'
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> passConfigurationOwnerIn: anAgentFolder to: aWorkSession [
	"When this work session configured anAgentFolder, aWorkSession, which stays on it with the same folder configuration, is named as the one that configured it (GtLAgentFolder>>#passConfigurationOwnerTo:)."

	anAgentFolder rereadManifest.
	anAgentFolder configurationOwnerName = workSession name ifFalse: [ ^ '' ].
	^ [ anAgentFolder passConfigurationOwnerTo: aWorkSession name.
	'; ' , aWorkSession titleAndName , ' is named as the one that configured it' ]
		on: Error
		do: [ :anError | 
			'; kept this work session as the one that configured it (' , anError messageText
				, ')' ]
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
	"What this work session's agent image alone wrote into a folder another work session keeps goes when nobody changed it, and its records with it; a failure keeps it and says why."

	^ [ (anAgentFolder releaseImageRecordsOf: workSession name)
		ifEmpty: [ '' ]
		ifNotEmpty: [ :theTouched | '; removed what its agent image wrote: ' , (', ' join: theTouched) ] ]
		on: Error
		do: [ :anError | '; kept what its agent image wrote (' , anError messageText , ')' ]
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
GtLWorkSessionDeletion >> removeTrust: aContext [
	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ aContext message: 'no agent folder' ].
	self otherUsersOfTrustFile
		ifNotEmpty: [ :theOthers | ^ aContext message: 'kept: ' , theOthers first titleAndName , ' uses the folder' ].
	self keepsTheSharedFolder
		ifTrue: [ ^ aContext message: 'kept: the shared folder stays for the next work session' ].
	(self trustFile notNil and: [ (aFolder trustAddedIn: self trustFile) notNil ])
		ifFalse: [ ^ aContext message: 'kept: the workbench did not add it' ].
	aContext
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

{ #category : 'accessing' }
GtLWorkSessionDeletion >> trustFile [
	"The file the agent of my work session keeps its trust of folders in, or nil."

	^ workSession spec agentKind
		ifNotNil: [ :aKind | [ aKind trustFileIn: workSession ] on: Error do: [ :anError | nil ] ]
]

{ #category : 'steps' }
GtLWorkSessionDeletion >> trustIntent [
	"What Remove trust will do for this folder, decided as removeTrust: decides it: the trust entry the workbench added in my trust file goes with the last work session on the folder that keeps its trust there."

	| aFolder |
	aFolder := workSession agentFolder.
	aFolder ifNil: [ ^ 'nothing: the work session has no agent folder' ].
	self otherUsersOfTrustFile
		ifNotEmpty: [ :theOthers | ^ 'keeps the trust entry: ' , theOthers first titleAndName , ' uses the folder' ].
	self keepsTheSharedFolder
		ifTrue: [ ^ 'keeps the trust entry: the shared folder stays for the next work session' ].
	^ (self trustFile notNil and: [ (aFolder trustAddedIn: self trustFile) notNil ])
		ifTrue: [ 'removes the trust entry the workbench added for '
				, aFolder directory fullName , ' in ' , self trustFile fullName ]
		ifFalse: [ 'keeps the trust entry: the workbench did not add it' ]
]
