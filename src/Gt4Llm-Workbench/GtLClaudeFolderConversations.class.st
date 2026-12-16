"
I am the conversations of one Claude folder (projects/*/<id>.jsonl): each project folder and transcript is read on its own, and of several copies of an id the latest is the conversation (GtLClaudeConversationToContinue). A pasted id is found by its file name.
"
Class {
	#name : 'GtLClaudeFolderConversations',
	#superclass : 'GtLAgentConversationStore',
	#instVars : [
		'home',
		'folderText',
		'claudeFolder'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeFolderConversations class >> workbench: aWorkbench claudeFolder: aDirectory [
	^ self new setWorkbench: aWorkbench claudeFolder: aDirectory
]

{ #category : 'instance creation' }
GtLClaudeFolderConversations class >> workbench: aWorkbench claudeFolder: aDirectory home: aHome [
	"aHome is the HOME of the agent that would continue a conversation, against which my texts name the folder."

	^ (self workbench: aWorkbench claudeFolder: aDirectory)
		setHome: aHome;
		yourself
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> claudeFolder [
	^ claudeFolder
]

{ #category : 'private' }
GtLClaudeFolderConversations >> conversationFrom: theCopies noting: theProblems [
	"theCopies are file -> modification time, the latest first."

	| aLatest |
	aLatest := theCopies first.
	^ [ (GtLClaudeConversationToContinue
		fromStoredSession: (GtLACPClaudeCodeStoredSession on: aLatest key)
		updatedAt: aLatest value
		claudeFolder: claudeFolder)
		noteRecordedFolderIn: workbench layout;
		noteOtherTranscripts: (theCopies allButFirst collect: [ :each | each key fullName ]);
		yourself ]
		on: Error
		do: [ :anError | 
			theProblems
				add: aLatest key fullName , ': cannot be read ('
						, (self folderReader reasonOf: anError at: aLatest key) , ')'.
			nil ]
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> conversationWithId: anId [
	"Found by its file name in the project folders, without reading the whole Claude folder, so it is as fresh as the files."

	| theFiles |
	theFiles := self folderReader transcriptsOf: anId.
	theFiles
		ifEmpty: [ ^ GtLClaudeConversationToContinue id: anId claudeFolder: claudeFolder ].
	^ (GtLClaudeConversationToContinue
		fromStoredSession: (GtLACPClaudeCodeStoredSession on: theFiles first)
		updatedAt: theFiles first modificationTime
		claudeFolder: claudeFolder)
		noteRecordedFolderIn: workbench layout;
		noteOtherTranscripts: (theFiles allButFirst collect: [ :each | each fullName ]);
		yourself
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> folderReader [
	^ GtLClaudeFolder on: claudeFolder
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> folderText [
	"As a person types it: the text I was given, a relative folder as typed for instance, else ~/… inside the HOME."

	^ folderText
		ifNil: [ GtLClaudeFolder
				textOf: claudeFolder
				in: (home ifNil: [ workbench agentHome ]) ]
]

{ #category : 'reading' }
GtLClaudeFolderConversations >> readConversationsNoting: theProblems [
	"Each project folder and transcript on its own; of several copies of an id the latest is the conversation."

	^ ((self folderReader transcriptCopiesNoting: theProblems) values
		collect: [ :each | self conversationFrom: each noting: theProblems ])
		reject: [ :each | each isNil ]
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> searchCaption [
	"The Claude folder is chosen in the Claude Code section, and people keep several (~/.claude-bedrock, ~/.claude-custom …): the form names the one it searches."

	^ 'Searches the conversations of the Claude folder ' , self folderText
		, ' (set under Claude Code)'
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> searchTooltip [
	^ 'Search the conversations of the Claude folder ' , self folderText
		, ' by title, id or recorded folder, or paste an id'
]

{ #category : 'initialization' }
GtLClaudeFolderConversations >> setFolderText: aString [
	folderText := aString
]

{ #category : 'initialization' }
GtLClaudeFolderConversations >> setHome: aHome [
	home := aHome
]

{ #category : 'initialization' }
GtLClaudeFolderConversations >> setWorkbench: aWorkbench claudeFolder: aDirectory [
	self setWorkbench: aWorkbench.
	claudeFolder := aDirectory
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> sourceText [
	^ 'the Claude folder ' , claudeFolder fullName
]
