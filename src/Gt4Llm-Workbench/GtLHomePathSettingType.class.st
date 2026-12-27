"
I am the type of a folder setting that an agent uses wherever it runs, such as the Claude folder: an absolute path, or `~` and `~/…` for the agent home.

A relative path would depend on the folder a process starts in, so I refuse it when it is typed; read from `settings.json` it leaves the setting at its default. An empty text means no folder.
"
Class {
	#name : 'GtLHomePathSettingType',
	#superclass : 'GtLPathSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLHomePathSettingType >> isAbsoluteOrInHome: aPath [
	^ (GtLClaudeFolder isTypedPathInHome: aPath) or: [ aPath beginsWith: '/' ]
]

{ #category : 'accessing' }
GtLHomePathSettingType >> name [
	^ 'path (absolute, or ~/… in the agent home)'
]

{ #category : 'converting' }
GtLHomePathSettingType >> problemOfJson: anObject [
	anObject ifNil: [ ^ nil ].
	(anObject isString
		and: [ anObject trimBoth isEmpty or: [ self isAbsoluteOrInHome: anObject trimBoth ] ])
		ifTrue: [ ^ nil ].
	^ 'not an absolute path or ~/… inside the agent home'
]

{ #category : 'parsing' }
GtLHomePathSettingType >> valueFrom: aString [
	| aPath |
	aPath := super valueFrom: aString.
	(aPath isNil or: [ self isAbsoluteOrInHome: aPath ])
		ifFalse: [ self error: 'an absolute path, or ~/… inside the agent home, not ' , aPath ].
	^ aPath
]
