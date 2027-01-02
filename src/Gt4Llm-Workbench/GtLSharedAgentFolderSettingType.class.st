"
I am the type of the setting Default shared agent folder ({{gtMethod:GtLWorkbenchSettings class>>#agentFolderSettings}}): empty for none, the name of a shared agent folder under `<root>/agents-shared/`, or the absolute path of an existing folder, stored as text, as {{gtMethod:GtLWorkbench>>#defaultSharedAgentFolderPolicy}} reads it.
"
Class {
	#name : 'GtLSharedAgentFolderSettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLSharedAgentFolderSettingType >> name [
	^ 'agent folder: empty (none), a shared agent folder''s name or an absolute path'
]

{ #category : 'converting' }
GtLSharedAgentFolderSettingType >> problemOfJson: anObject [
	anObject isNil ifTrue: [ ^ nil ].
	anObject isString ifFalse: [ ^ 'not a text: ' , self name ].
	^ self problemOfText: anObject
]

{ #category : 'converting' }
GtLSharedAgentFolderSettingType >> problemOfText: aString [
	| aText |
	aText := aString trimBoth.
	aText isEmpty ifTrue: [ ^ nil ].
	(GtLHost current isAbsolutePath: aText)
		ifTrue: [ ^ (aText allSatisfy: [ :each | each = $/ or: [ each = $. ] ])
				ifTrue: [ 'no agent folder ' , aText printString
						, ': the root of the file system cannot be an agent folder' ]
				ifFalse: [ nil ] ].
	^ (GtLExplicitNamingPolicy problemsOfFolderName: aText)
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theProblems | 
			'no agent folder ' , aText printString
				, ': the name of a shared agent folder (lower-case letters a-z, digits and -) or the absolute path of an existing folder; '
				, ('; ' join: theProblems) ]
]

{ #category : 'printing' }
GtLSharedAgentFolderSettingType >> textOf: aValue [
	^ aValue ifNil: [ '' ]
]

{ #category : 'parsing' }
GtLSharedAgentFolderSettingType >> valueFrom: aString [
	| aText |
	aText := aString trimBoth.
	aText isEmpty ifTrue: [ ^ nil ].
	(self problemOfText: aText) ifNotNil: [ :aProblem | self error: aProblem ].
	^ aText
]
