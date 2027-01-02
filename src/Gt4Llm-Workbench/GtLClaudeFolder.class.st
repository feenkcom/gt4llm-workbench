"
I am a Claude folder, the folder Claude Code runs with (CLAUDE_CONFIG_DIR), as the workbench reads and writes it: its login and the transcripts of its conversations.

Its projects folder holds one project per agent folder, named by Claude's slug of the folder's path ({{gtMethod:GtLClaudeFolder class>>#slugOfPath:}}), with one transcript `<id>.jsonl` per conversation. {{gtMethod:GtLClaudeFolder>>#transcriptsOf:}} and {{gtMethod:GtLClaudeFolder>>#transcriptCopiesNoting:}} find them as gt4llm's {{gtClass:GtLClaudeCodeSessionStore}} does, the latest copy first; orphaned and superseded files are not transcripts. {{gtMethod:GtLClaudeFolder>>#hasLogin}} says whether a chosen folder has its .claude.json, without which Claude Code stops at its first-run onboarding.

My class side has the rules of a folder as a person types it: ~ is the HOME of the agent ({{gtMethod:GtLClaudeFolder class>>#fileAtTypedPath:home:ifNotInHome:}}), Claude's default ~/.claude is stored as none however it is typed ({{gtMethod:GtLClaudeFolder class>>#storedPathOf:home:}}), and textOf:in: names a folder as ~/… again.

To continue a conversation in another agent folder I copy its transcript into that folder's project, never over a different file ({{gtMethod:GtLClaudeFolder>>#copyTranscript:of:into:through:}}), and rename its other copies to `<id>.superseded-<time>.jsonl`, which Claude Code and the store skip ({{gtMethod:GtLClaudeFolder>>#setAsideTranscriptsOf:besides:at:through:}}); the Claude Code agent kind decides when.

Claude's default memory of an agent folder is `memory` in its project, or in the project of the git repository root the folder is in, which a worktree shares with its main repository ({{gtMethod:GtLClaudeFolder>>#memoryDirectoryOf:}}, {{gtMethod:GtLClaudeFolder class>>#gitRepositoryRootOf:}}).
"
Class {
	#name : 'GtLClaudeFolder',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'typed paths' }
GtLClaudeFolder class >> defaultDirectoryIn: aHome [
	"Claude's default folder, the one Claude Code uses without CLAUDE_CONFIG_DIR."

	^ aHome / '.claude'
]

{ #category : 'typed paths' }
GtLClaudeFolder class >> fileAtTypedPath: aPath home: aHome ifNotInHome: aBlock [
	"~ and ~/ are aHome, and ~/rest is rest inside aHome, also when rest starts with a slash; aBlock answers for any other path."

	(self isTypedPathInHome: aPath) ifFalse: [ ^ aBlock value ].
	^ (aPath allButFirst substrings: '/')
		inject: aHome
		into: [ :aFolder :each | aFolder / each ]
]

{ #category : 'accessing' }
GtLClaudeFolder class >> gitRepositoryRootOf: aDirectory [
	"The root of the git repository aDirectory is in (a folder with .git), or nil; for a worktree (.git a file naming .../.git/worktrees/...), the root of its main repository, which Claude Code's memory is keyed on too."

	| aFolder |
	aFolder := aDirectory.
	[ aFolder isNil ]
		whileFalse: [ | aGit |
			aGit := aFolder / '.git'.
			aGit isDirectory ifTrue: [ ^ aFolder ].
			aGit isFile
				ifTrue: [ ^ (self mainRepositoryOfWorktreeFile: aGit) ifNil: [ aFolder ] ].
			aFolder := aFolder isRoot ifTrue: [ nil ] ifFalse: [ aFolder parent ] ].
	^ nil
]

{ #category : 'typed paths' }
GtLClaudeFolder class >> isTypedPathInHome: aPath [
	^ aPath = '~' or: [ aPath beginsWith: '~/' ]
]

{ #category : 'accessing' }
GtLClaudeFolder class >> mainRepositoryOfWorktreeFile: aGitFile [
	"The main repository of a worktree whose .git file says gitdir: <main>/.git/worktrees/<name>; nil otherwise. A relative gitdir (git worktree add --relative-paths) is relative to the folder of the .git file."

	| aLine anIndex aPath |
	aLine := [ aGitFile contents lines
			ifEmpty: [ '' ]
			ifNotEmpty: [ :theLines | theLines first trimBoth ] ]
			on: Error
			do: [ :anError | anError return: '' ].
	(aLine beginsWith: 'gitdir:') ifFalse: [ ^ nil ].
	aLine := (aLine allButFirst: 'gitdir:' size) trimBoth.
	anIndex := aLine indexOfSubCollection: '/.git/worktrees/'.
	anIndex = 0 ifTrue: [ ^ nil ].
	aPath := aLine first: anIndex - 1.
	^ (aPath beginsWith: '/')
		ifTrue: [ aGitFile fileSystem referenceTo: aPath ]
		ifFalse: [ (aGitFile parent resolveString: aPath) canonicalize ]
]

{ #category : 'instance creation' }
GtLClaudeFolder class >> on: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'file names' }
GtLClaudeFolder class >> slugOf: aFolder [
	^ self slugOfPath: aFolder fullName
]

{ #category : 'file names' }
GtLClaudeFolder class >> slugOfPath: aString [
	"Claude Code's project folder name, as gt4llm's session layer makes it."

	^ GtLClaudeCodeSessionStore slugOfPath: aString
]

{ #category : 'typed paths' }
GtLClaudeFolder class >> storedPathOf: aTypedPathOrNil home: aHome [
	"The Claude folder a person typed, as a setup stores it: ~ is aHome, the HOME of the agent; nil for none and for Claude's default, however it is typed, which Claude Code finds without CLAUDE_CONFIG_DIR (its .claude.json then stays in the home). A relative path stays as typed: the setup refuses it."

	| aPath aFolder |
	aPath := (aTypedPathOrNil ifNil: [ '' ]) trimBoth.
	aPath ifEmpty: [ ^ nil ].
	aFolder := self
			fileAtTypedPath: aPath
			home: aHome
			ifNotInHome: [ (aPath beginsWith: '/') ifFalse: [ ^ aPath ].
				aHome fileSystem referenceTo: aPath ].
	aFolder := self on: aFolder canonicalize.
	^ (aFolder isDefaultIn: aHome) ifFalse: [ aFolder directory fullName ]
]

{ #category : 'printing' }
GtLClaudeFolder class >> textOf: aFile in: aHome [
	"As a person types it: ~/… inside aHome, else the full path."

	| aHomeName |
	aHomeName := aHome fullName.
	aFile fullName = aHomeName ifTrue: [ ^ '~' ].
	^ (aFile fullName beginsWith: (aHomeName copyWith: $/))
		ifTrue: [ '~/' , (aFile fullName allButFirst: aHomeName size + 1) ]
		ifFalse: [ aFile fullName ]
]

{ #category : 'private' }
GtLClaudeFolder >> childrenOf: aFolder noting: theProblems [
	^ [ aFolder children ]
		on: Error
		do: [ :anError | 
			theProblems
				add: aFolder fullName , ': cannot be listed (' , (self reasonOf: anError at: aFolder)
						, ')'.
			#() ]
]

{ #category : 'writing' }
GtLClaudeFolder >> copyTranscript: aSource of: anId into: anAgentFolderDirectory through: aHost [
	"Into my transcript of anId in the project of anAgentFolderDirectory. The source is that transcript when the new agent folder is the recorded one, in the same Claude folder: nothing moves. A different file already there is never replaced; the same one is kept, and a sidecar folder a copy left half done is completed."

	| aTarget aSidecar aTargetSidecar theMissing |
	aTarget := self transcriptFileOf: anId in: anAgentFolderDirectory.
	aSource fullName = aTarget fullName ifTrue: [ ^ #inPlace ].
	(aTarget exists and: [ aTarget binaryContents ~= aSource binaryContents ])
		ifTrue: [ self
				error: 'another transcript is at ' , aTarget fullName , ': nothing was copied' ].
	aSidecar := aSource parent / anId.
	aTargetSidecar := aTarget parent / anId.
	theMissing := self filesOf: aSidecar missingIn: aTargetSidecar.
	aTarget exists ifFalse: [ aHost copyFile: aSource to: aTarget ].
	theMissing
		do: [ :each | 
			| aCopy |
			aCopy := aTargetSidecar resolve: (each relativeTo: aSidecar).
			aHost copyFile: each to: aCopy ].
	^ #copied
]

{ #category : 'accessing' }
GtLClaudeFolder >> directory [
	^ directory
]

{ #category : 'private' }
GtLClaudeFolder >> filesOf: aSidecar missingIn: aTargetSidecar [
	aSidecar isDirectory ifFalse: [ ^ #() ].
	^ aSidecar allFiles
		reject: [ :each | 
			| aCopy |
			aCopy := aTargetSidecar resolve: (each relativeTo: aSidecar).
			aCopy exists
				and: [ aCopy binaryContents = each binaryContents
						or: [ self error: 'another file is at ' , aCopy fullName , ': nothing was copied' ] ] ]
]

{ #category : 'views' }
GtLClaudeFolder >> gtFolderFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Claude folder';
		priority: 5;
		question: 'Where is this Claude folder, is Claude Code logged in there, did it go through its first-run onboarding, and where are its conversations?';
		items: [ {'Folder' -> directory.
				'Logged in (.claude.json)' -> self hasLogin.
				'First-run onboarding done' -> self hasCompletedOnboarding.
				'User settings' -> (directory / 'settings.json').
				'Conversations (projects)' -> self projectsDirectory} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLClaudeFolder >> hasCompletedOnboarding [
	"Whether Claude Code went through its first-run onboarding (the theme, the security notes) with this folder as CLAUDE_CONFIG_DIR: its .claude.json says so. A run through ACP writes a .claude.json without it, so a login alone does not tell; a Terminal run stops at the onboarding until it is done."

	| aFile |
	aFile := directory / '.claude.json'.
	aFile exists ifFalse: [ ^ false ].
	^ [ ((GtLCanonicalJson readFile: aFile)
		at: 'hasCompletedOnboarding'
		ifAbsent: [ false ]) = true ] on: Error do: [ :anError | false ]
]

{ #category : 'testing' }
GtLClaudeFolder >> hasLogin [
	"Claude Code keeps the login and onboarding of a folder it runs with as CLAUDE_CONFIG_DIR in the folder's .claude.json."

	^ (directory / '.claude.json') exists
]

{ #category : 'testing' }
GtLClaudeFolder >> isDefaultIn: aHome [
	^ directory canonicalize fullName
		= (self class defaultDirectoryIn: aHome) canonicalize fullName
]

{ #category : 'testing' }
GtLClaudeFolder >> isTranscriptFile: aFile [
	"As the gt4llm store reads them (GtLClaudeCodeSessionStore class>>#isSessionFileName:): neither orphaned nor superseded files."

	^ GtLClaudeCodeSessionStore isSessionFileName: aFile basename
]

{ #category : 'private' }
GtLClaudeFolder >> latestFirst: theFileTimes [
	"file -> modification time pairs, the latest first."

	^ theFileTimes asArray sorted: [ :each | each value ] descending
]

{ #category : 'accessing' }
GtLClaudeFolder >> memoryDirectoryOf: aFolder [
	"Claude Code's own memory of an agent started in aFolder: the memory of its project, the git repository's root when aFolder is inside one, else aFolder."

	^ self projectsDirectory
		/ (self class
				slugOf: ((self class gitRepositoryRootOf: aFolder) ifNil: [ aFolder ]))
		/ 'memory'
]

{ #category : 'printing' }
GtLClaudeFolder >> printOn: aStream [
	aStream
		nextPutAll: 'Claude folder ';
		nextPutAll: directory fullName
]

{ #category : 'accessing' }
GtLClaudeFolder >> projectsDirectory [
	^ directory / 'projects'
]

{ #category : 'private' }
GtLClaudeFolder >> reasonOf: anError at: aFile [
	"File errors often say only the path, which the problem names already."

	| aText |
	aText := anError messageText ifNil: [ '' ].
	^ ((aText copyReplaceAll: aFile fullName with: '')
		allSatisfy: [ :each | '''" ' includes: each ])
		ifTrue: [ anError class name asString ]
		ifFalse: [ aText ]
]

{ #category : 'writing' }
GtLClaudeFolder >> setAsideTranscriptsOf: anId besides: aTarget at: aDateAndTime through: aHost [
	"Every other <anId>.jsonl of mine is renamed to <anId>.superseded-<yyyymmdd-hhmm>.jsonl in its own folder, which Claude Code and gt4llm's store skip; its sidecar folder stays. Answers the from -> to paths."

	^ ((self transcriptsOf: anId)
		reject: [ :each | each fullName = aTarget fullName ])
		collect: [ :each | 
			| aFrom aRenamed |
			aFrom := each fullName.
			aRenamed := self supersededFileFor: each at: aDateAndTime.
			aHost rename: each to: aRenamed.
			aFrom -> aRenamed fullName ]
]

{ #category : 'initialization' }
GtLClaudeFolder >> setDirectory: aDirectory [
	directory := aDirectory
]

{ #category : 'private' }
GtLClaudeFolder >> supersededFileFor: aTranscript at: aDateAndTime [
	| aBase aFile anAttempt |
	aBase := aTranscript basenameWithoutExtension , '.superseded-'
			, (GtLIdGenerator stampOf: aDateAndTime).
	aFile := aTranscript parent / (aBase , '.jsonl').
	anAttempt := 1.
	[ aFile exists ]
		whileTrue: [ anAttempt := anAttempt + 1.
			aFile := aTranscript parent
					/ (aBase , '-' , anAttempt printString , '.jsonl') ].
	^ aFile
]

{ #category : 'printing' }
GtLClaudeFolder >> textIn: aHome [
	^ self class textOf: directory in: aHome
]

{ #category : 'reading' }
GtLClaudeFolder >> transcriptCopiesNoting: theProblems [
	"Every transcript of the project folders by conversation id, as file -> modification time, the latest first. A folder that cannot be listed is a problem in theProblems; a file gone since its folder was listed is skipped."

	| theCopies |
	theCopies := Dictionary new.
	self projectsDirectory isDirectory ifFalse: [ ^ theCopies ].
	(self childrenOf: self projectsDirectory noting: theProblems)
		do: [ :aProject | 
			aProject isDirectory
				ifTrue: [ (self childrenOf: aProject noting: theProblems)
						do: [ :aFile | 
							((self isTranscriptFile: aFile) and: [ aFile isFile ])
								ifTrue: [ [ (theCopies
										at: aFile basenameWithoutExtension
										ifAbsentPut: [ OrderedCollection new ])
										add: aFile -> aFile modificationTime ]
										on: FileDoesNotExistException
										do: [ :anError | nil ] ] ] ] ].
	theCopies
		keysAndValuesDo: [ :anId :theFiles | theCopies at: anId put: (self latestFirst: theFiles) ].
	^ theCopies
]

{ #category : 'accessing' }
GtLClaudeFolder >> transcriptFileOf: aConversationId in: aFolder [
	^ (GtLClaudeCodeSessionStore on: directory)
		sessionFileOf: aConversationId
		inProjectOf: aFolder
]

{ #category : 'reading' }
GtLClaudeFolder >> transcriptsOf: anId [
	"Every <anId>.jsonl of the project folders, the latest first, as gt4llm's session store finds them (GtLClaudeCodeSessionStore>>#copiesOfSessionId:). The name is compared exactly: a case-insensitive disk also finds the file for an id typed in another case."

	(GtLClaudeConversationToContinue isConversationId: anId) ifFalse: [ ^ #() ].
	^ (GtLClaudeCodeSessionStore on: directory) copiesOfSessionId: anId
]
