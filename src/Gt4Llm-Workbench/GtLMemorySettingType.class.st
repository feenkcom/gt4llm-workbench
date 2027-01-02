"
I am the type of the setting Claude Code memory of new work sessions ({{gtMethod:GtLWorkbenchSettings class>>#memorySettings}}): empty for Claude's default, off, the name of a memory folder under the root or an absolute path, the words in any case, stored as text, as {{gtMethod:GtLClaudeMemory class>>#fromText:in:}} reads it.
"
Class {
	#name : 'GtLMemorySettingType',
	#superclass : 'GtLSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLMemorySettingType >> name [
	^ 'memory: empty (Claude''s default), off, a memory folder''s name or an absolute path'
]

{ #category : 'converting' }
GtLMemorySettingType >> problemOfJson: anObject [
	anObject isNil ifTrue: [ ^ nil ].
	anObject isString ifFalse: [ ^ 'not a text: ' , self name ].
	^ GtLClaudeMemory problemOfText: anObject
]

{ #category : 'printing' }
GtLMemorySettingType >> textOf: aValue [
	^ aValue ifNil: [ '' ]
]

{ #category : 'parsing' }
GtLMemorySettingType >> valueFrom: aString [
	| aText |
	aText := aString trimBoth.
	(aText isEmpty
		or: [ (GtLClaudeMemory keywordOf: aText) = GtLClaudeMemory agentFolderText ])
		ifTrue: [ ^ nil ].
	(GtLClaudeMemory problemOfText: aText)
		ifNotNil: [ :aProblem | self error: aProblem ].
	^ (GtLClaudeMemory keywordOf: aText) ifNil: [ aText ]
]
