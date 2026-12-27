"
I am a configuration part that copies files, given by their paths, into one folder of the agent folder.

My subclasses say which folder, as the agent kind reads it ({{gtMethod:GtLCopiedFilesPart>>#targetFolderFor:}}): {{gtClass:GtLSkillsPart}}, {{gtClass:GtLSubAgentsPart}} and {{gtClass:GtLRulesPart}}. A source is a file, copied under its name, or a folder, copied with its tree; a source that does not exist gives nothing. The sources are read in the workbench image, on the file system of the work session, and only the paths given are read: nothing comes from the user's own ~/.claude unless a source names it.

The files I write are the workbench's, recorded in the manifest of the agent folder. An agent kind without that folder gets nothing, and the New session form says so in a note ({{gtMethod:GtLCopiedFilesPart>>#notesFor:}}).
"
Class {
	#name : 'GtLCopiedFilesPart',
	#superclass : 'GtLAgentConfigurationPart',
	#instVars : [
		'sources'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLCopiedFilesPart class >> isAbstract [
	^ self == GtLCopiedFilesPart
]

{ #category : 'instance creation' }
GtLCopiedFilesPart class >> sources: aCollectionOfPaths [
	^ self new sources: aCollectionOfPaths
]

{ #category : 'writing' }
GtLCopiedFilesPart >> copy: aSource into: anAgentFolder at: aTargetFolder [
	"A file is copied under its name; a folder keeps its name and its tree."

	^ ((self filesOf: aSource)
		collect: [ :aFile | 
			anAgentFolder
				writeOwnedFile: aTargetFolder , '/' , (aFile relativeTo: aSource parent) pathString
				contents: aFile contents ]) reject: [ :each | each isNil ]
]

{ #category : 'writing' }
GtLCopiedFilesPart >> filesOf: aSource [
	"A file is itself; a folder gives its files in the order of their paths."

	aSource exists ifFalse: [ ^ #() ].
	^ aSource isDirectory
		ifTrue: [ aSource allFiles asSortedCollection: [ :a :b | a fullName <= b fullName ] ]
		ifFalse: [ {aSource} ]
]

{ #category : 'accessing' }
GtLCopiedFilesPart >> kindLabel [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLCopiedFilesPart >> label [
	^ self kindLabel , ' ('
		, (', ' join: (self sources collect: [ :each | each asFileReference basename ]))
		, ')'
]

{ #category : 'validating' }
GtLCopiedFilesPart >> notesFor: aRequest [
	^ (aRequest agentKind notNil
		and: [ (self targetFolderFor: aRequest agentKind) isNil ])
		ifTrue: [ {aRequest agentKind label , ' reads no ' , self kindLabel asLowercase , ': '
					, self label , ' is not written into its agent folder'} ]
		ifFalse: [ #() ]
]

{ #category : 'persistence' }
GtLCopiedFilesPart >> readSpecParameters: aDictionary [
	sources := (aDictionary at: 'sources' ifAbsent: [ #() ]) asArray
]

{ #category : 'accessing' }
GtLCopiedFilesPart >> sources [
	^ sources ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLCopiedFilesPart >> sources: aCollectionOfPaths [
	sources := (aCollectionOfPaths collect: [ :each | each asString ]) asArray
]

{ #category : 'accessing' }
GtLCopiedFilesPart >> targetFolderFor: anAgentKind [
	"The folder of the agent folder I copy into, relative to it, as anAgentKind reads it; nil when its agent reads none."

	^ self subclassResponsibility
]

{ #category : 'persistence' }
GtLCopiedFilesPart >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'sources' put: self sources
]

{ #category : 'writing' }
GtLCopiedFilesPart >> writeTo: anAgentFolder for: anAgentKind [
	"Nothing for an agent kind that reads none of my files (notesFor: says so)."

	| aTarget theWritten |
	aTarget := (self targetFolderFor: (self kindWritingInto: anAgentKind))
			ifNil: [ ^ nil ].
	theWritten := self sources
			flatCollect: [ :aPath | 
				self
					copy: (anAgentFolder sourceReferenceTo: aPath)
					into: anAgentFolder
					at: aTarget ].
	^ theWritten
		ifEmpty: [ nil ]
		ifNotEmpty: [ anAgentFolder directory resolveString: aTarget ]
]
