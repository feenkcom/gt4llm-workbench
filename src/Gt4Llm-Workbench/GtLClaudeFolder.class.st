"
I am a Claude configuration folder (Claude's default ~/.claude, or the one a request, a profile or the setting claudeFolder chooses) as the workbench reads it: its projects folder holds one project per agent folder, named by Claude's slug of the folder's path (slugOfPath: on my class side), with the transcripts <id>.jsonl of its conversations. Of several copies of one conversation the latest is the conversation (latestFirst:); orphaned and superseded copies are not transcripts.
My class side has the rules of a folder as a person types it: ~ is the HOME of the agent (fileAtTypedPath:home:ifNotInHome:), Claude's default is stored as none however it is typed (storedPathOf:home:), and textOf:in: names a folder as ~/… again; hasLogin says whether a chosen folder has its .claude.json. I also do the file work of continuing a conversation: copying a transcript in (copyTranscript:of:into:) and setting the other copies aside (setAsideTranscriptsOf:besides:at:); the Claude Code kind decides when.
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

{ #category : 'typed paths' }
GtLClaudeFolder class >> isTypedPathInHome: aPath [
	^ aPath = '~' or: [ aPath beginsWith: '~/' ]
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
	"Claude Code's project folder name: every character but an ASCII letter or digit becomes -, as it named the project of a folder with a space, +, é and parentheses (claude 2.1.345)."

	^ aString
		collect: [ :each | 
			(each isAlphaNumeric and: [ each asInteger < 128 ])
				ifTrue: [ each ]
				ifFalse: [ $- ] ]
]

{ #category : 'file names' }
GtLClaudeFolder class >> stampOf: aDateAndTime [
	"The stamp of a superseded transcript's name: yyyymmdd-hhmm."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: (aDateAndTime year printPaddedWith: $0 to: 4);
				nextPutAll: (aDateAndTime month printPaddedWith: $0 to: 2);
				nextPutAll: (aDateAndTime dayOfMonth printPaddedWith: $0 to: 2);
				nextPut: $-;
				nextPutAll: (aDateAndTime hour printPaddedWith: $0 to: 2);
				nextPutAll: (aDateAndTime minute printPaddedWith: $0 to: 2) ]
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
GtLClaudeFolder >> copyTranscript: aSource of: anId into: anAgentFolderDirectory [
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
	aTarget exists
		ifFalse: [ aTarget parent ensureCreateDirectory.
			aSource copyTo: aTarget ].
	theMissing
		do: [ :each | 
			| aCopy |
			aCopy := aTargetSidecar resolve: (each relativeTo: aSidecar).
			aCopy parent ensureCreateDirectory.
			each copyTo: aCopy ].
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
	"As the gt4llm store reads them: neither orphaned nor superseded files."

	^ (aFile basename endsWith: '.jsonl')
		and: [ (aFile basename includesSubstring: '.orphaned-') not
				and: [ (aFile basename includesSubstring: '.superseded-') not ] ]
]

{ #category : 'private' }
GtLClaudeFolder >> latestFirst: theFileTimes [
	"file -> modification time pairs, the latest first."

	^ theFileTimes asArray sorted: [ :each | each value ] descending
]

{ #category : 'printing' }
GtLClaudeFolder >> printOn: aStream [
	aStream
		nextPutAll: 'Claude folder ';
		nextPutAll: directory fullName
]

{ #category : 'accessing' }
GtLClaudeFolder >> projectDirectoryOf: aFolder [
	"Where Claude keeps the conversations it has in aFolder."

	^ self projectsDirectory / (self class slugOf: aFolder)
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
GtLClaudeFolder >> setAsideTranscriptsOf: anId besides: aTarget at: aDateAndTime [
	"Every other <anId>.jsonl of mine is renamed to <anId>.superseded-<yyyymmdd-hhmm>.jsonl in its own folder, which Claude Code and gt4llm's store skip; its sidecar folder stays. Answers the from -> to paths."

	^ ((self transcriptsOf: anId)
		reject: [ :each | each fullName = aTarget fullName ])
		collect: [ :each | 
			| aFrom aRenamed |
			aFrom := each fullName.
			aRenamed := self supersededFileFor: each at: aDateAndTime.
			each renameTo: aRenamed basename.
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
			, (self class stampOf: aDateAndTime).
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
	^ (self projectDirectoryOf: aFolder) / (aConversationId , '.jsonl')
]

{ #category : 'reading' }
GtLClaudeFolder >> transcriptsOf: anId [
	"Every <anId>.jsonl of the project folders, the latest first. The name is compared exactly: a case-insensitive disk also finds the file for an id typed in another case. A file gone since the folder was listed is skipped."

	| theFound |
	(GtLClaudeConversationToContinue isConversationId: anId) ifFalse: [ ^ #() ].
	self projectsDirectory isDirectory ifFalse: [ ^ #() ].
	theFound := OrderedCollection new.
	self projectsDirectory directories
		do: [ :aProject | 
			| aFile |
			aFile := aProject / (anId , '.jsonl').
			(aFile exists and: [ aProject childNames includes: aFile basename ])
				ifTrue: [ [ theFound add: aFile -> aFile modificationTime ]
						on: FileDoesNotExistException
						do: [ :anError | nil ] ] ].
	^ (self latestFirst: theFound) collect: [ :each | each key ]
]
