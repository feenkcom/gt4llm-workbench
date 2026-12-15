"
I am the conversations of one Claude folder (projects/*/<id>.jsonl): each project folder and transcript is read on its own, and of several copies of an id the latest is the conversation (GtLClaudeConversationToContinue). A pasted id is found by its file name.
"
Class {
	#name : 'GtLClaudeFolderConversations',
	#superclass : 'GtLAgentConversations',
	#instVars : [
		'configDirectory',
		'home',
		'folderText'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeFolderConversations class >> workbench: aWorkbench configDirectory: aDirectory [
	^ self new setWorkbench: aWorkbench configDirectory: aDirectory
]

{ #category : 'instance creation' }
GtLClaudeFolderConversations class >> workbench: aWorkbench configDirectory: aDirectory home: aHome [
	"aHome is the HOME of the agent that would continue a conversation, against which my texts name the folder."

	^ (self workbench: aWorkbench configDirectory: aDirectory)
		setHome: aHome;
		yourself
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> claudeFolder [
	^ GtLClaudeFolder on: configDirectory
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> configDirectory [
	^ configDirectory
]

{ #category : 'private' }
GtLClaudeFolderConversations >> conversationFrom: theCopies noting: theProblems [
	"theCopies are file -> modification time, the latest first."

	| aLatest |
	aLatest := theCopies first.
	^ [ (GtLClaudeConversationToContinue
		fromStoredSession: (GtLACPClaudeCodeStoredSession on: aLatest key)
		updatedAt: aLatest value
		configDirectory: configDirectory)
		noteRecordedFolderIn: workbench layout;
		noteOtherTranscripts: (theCopies allButFirst collect: [ :each | each key fullName ]);
		yourself ]
		on: Error
		do: [ :anError | 
			theProblems
				add: aLatest key fullName , ': cannot be read ('
						, (self claudeFolder reasonOf: anError at: aLatest key) , ')'.
			nil ]
]

{ #category : 'accessing' }
GtLClaudeFolderConversations >> conversationWithId: anId [
	"Found by its file name in the project folders, without reading the whole Claude folder, so it is as fresh as the files."

	| theFiles |
	theFiles := self claudeFolder transcriptsOf: anId.
	theFiles
		ifEmpty: [ ^ GtLClaudeConversationToContinue id: anId configDirectory: configDirectory ].
	^ (GtLClaudeConversationToContinue
		fromStoredSession: (GtLACPClaudeCodeStoredSession on: theFiles first)
		updatedAt: theFiles first modificationTime
		configDirectory: configDirectory)
		noteRecordedFolderIn: workbench layout;
		noteOtherTranscripts: (theFiles allButFirst collect: [ :each | each fullName ]);
		yourself
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> folderText [
	"As a person types it: the text I was given, a relative folder as typed for instance, else ~/… inside the HOME."

	^ folderText
		ifNil: [ GtLClaudeFolder
				textOf: configDirectory
				in: (home ifNil: [ workbench agentHome ]) ]
]

{ #category : 'reading' }
GtLClaudeFolderConversations >> readConversationsNoting: theProblems [
	"Each project folder and transcript on its own; of several copies of an id the latest is the conversation."

	^ ((self claudeFolder transcriptCopiesNoting: theProblems) values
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
GtLClaudeFolderConversations >> setWorkbench: aWorkbench configDirectory: aDirectory [
	self setWorkbench: aWorkbench.
	configDirectory := aDirectory
]

{ #category : 'printing' }
GtLClaudeFolderConversations >> sourceText [
	^ 'the Claude folder ' , configDirectory fullName
]
