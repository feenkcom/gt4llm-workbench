"
I am the agent folder policy that creates a new folder for the agent under the root's `agents/`, named like the work session; I am the default.

A Delete keeps my folder unless it is Delete with agent folder; either way Claude Code keeps the conversations and the memory of the folder in its Claude folder, by the folder's path. So that a new work session never continues the conversations of an earlier folder, a folder name the user gives is refused when its agent folder exists already, also under a name that differs only in case or that Claude Code takes for the same project, and when the Claude project of that path holds transcripts ({{gtMethod:GtLNewAgentFolderPolicy>>#problemsFor:}}); to use such a folder, the user chooses an existing folder ({{gtClass:GtLExistingAgentFolderPolicy}}).
"
Class {
	#name : 'GtLNewAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'form' }
GtLNewAgentFolderPolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'New folder'
]

{ #category : 'persistence' }
GtLNewAgentFolderPolicy class >> jsonType [
	^ 'new'
]

{ #category : 'form' }
GtLNewAgentFolderPolicy class >> useFormText: aString in: aRequest [
	aRequest useNewAgentFolder
]

{ #category : 'validating' }
GtLNewAgentFolderPolicy >> claudeProjectTranscriptsOf: aFolder for: aRequest [
	"The transcripts Claude Code keeps in the project of aFolder, in the Claude folder of aRequest's Claude Code; none for another agent or a Claude folder that cannot be told."

	| aKind aProject |
	aKind := aRequest claudeAgentKind ifNil: [ ^ #() ].
	aProject := [ (GtLClaudeFolder
			on: (aKind claudeFolderFor: aRequest spec in: aRequest workbench))
			projectsDirectory / (GtLClaudeFolder slugOf: aFolder) ]
			on: Error
			do: [ :anError | ^ #() ].
	aProject isDirectory ifFalse: [ ^ #() ].
	^ aProject files select: [ :each | each extension = 'jsonl' ]
]

{ #category : 'resolving' }
GtLNewAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ aLayout agentsDirectory / aSessionDirectory basename
]

{ #category : 'form' }
GtLNewAgentFolderPolicy >> formChoice [
	^ #newFolder
]

{ #category : 'testing' }
GtLNewAgentFolderPolicy >> isDefault [
	^ true
]

{ #category : 'accessing' }
GtLNewAgentFolderPolicy >> label [
	^ 'new folder under agents/'
]

{ #category : 'validating' }
GtLNewAgentFolderPolicy >> problemsFor: aRequestOrNil [
	"An agent folder that outlived its work session (Delete keeps it) would share its Claude conversations with the new one: the user chooses it as Existing folder instead. So would a folder of that name deleted with Delete with agent folder, since Claude Code keeps the conversations and the memory of a folder in its Claude folder's project, by the folder's path: a name whose project holds transcripts is refused too, unless the request continues a conversation, which then finds its transcript there or brings it in. Only a folder name the user gave is known before Create."

	| aName aLayout aFolder |
	aRequestOrNil ifNil: [ ^ #() ].
	aRequestOrNil hasAgent ifFalse: [ ^ #() ].
	aName := aRequestOrNil namingPolicy folderName ifNil: [ ^ #() ].
	aLayout := aRequestOrNil workbench layout.
	aFolder := self folderFor: aLayout sessionsDirectory / aName layout: aLayout.
	(aLayout folderLike: aFolder for: aRequestOrNil)
		ifNotNil: [ :anExisting | 
			^ {'an agent folder agents/' , anExisting basename
					, ' exists: choose Existing folder to use it, or another name'} ].
	aRequestOrNil isContinuingAConversation ifTrue: [ ^ #() ].
	^ (self claudeProjectTranscriptsOf: aFolder for: aRequestOrNil)
		ifEmpty: [ #() ]
		ifNotEmpty: [ :theTranscripts | 
			{'Claude Code keeps ' , theTranscripts size printString
					, (theTranscripts size = 1
							ifTrue: [ ' conversation' ]
							ifFalse: [ ' conversations' ]) , ' of an earlier agent folder agents/'
					, aFolder basename , ' in ' , theTranscripts first parent fullName
					, ': a new agent folder of that name would continue with '
					, (theTranscripts size = 1 ifTrue: [ 'it and its' ] ifFalse: [ 'them and their' ])
					, ' memory; choose another name, or Existing folder to continue there'} ]
]

{ #category : 'form' }
GtLNewAgentFolderPolicy >> summaryText [
	^ 'new folder'
]
