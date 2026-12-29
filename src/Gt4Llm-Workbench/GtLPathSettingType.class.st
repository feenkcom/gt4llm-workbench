"
I am the type of a path setting, such as the agent home: an absolute path, trimmed; an empty text means no path.

A relative path would depend on the folder a process starts in, so I refuse it when it is typed, and read from `settings.json` it leaves the setting at its default ({{gtMethod:GtLWorkbenchSettingsExamples>>#aPathSettingTakesOnlyAnAbsolutePath}}). What is absolute is the rule of the host of this VM ({{gtMethod:GtLHost>>#isAbsolutePath:}}): `/…` on macOS and Linux, `C:\…` or `\\server\share` on Windows ({{gtMethod:GtLWorkbenchSettingsExamples>>#aPathSettingIsAbsoluteByTheRuleOfTheHost}}). {{gtClass:GtLHomePathSettingType}} also takes `~/…` for the agent home.
"
Class {
	#name : 'GtLPathSettingType',
	#superclass : 'GtLTextSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLPathSettingType >> accepts: aPath [
	"A relative path would depend on the folder a process starts in. The settings name folders of the machine the workbench image runs on, so the host of this VM says which paths are absolute (GtLHost>>#isAbsolutePath:)."

	^ GtLHost current isAbsolutePath: aPath
]

{ #category : 'accessing' }
GtLPathSettingType >> expectedText [
	^ 'an absolute path'
]

{ #category : 'accessing' }
GtLPathSettingType >> name [
	^ 'path'
]

{ #category : 'converting' }
GtLPathSettingType >> problemOfJson: anObject [
	anObject ifNil: [ ^ nil ].
	(anObject isString
		and: [ anObject trimBoth isEmpty or: [ self accepts: anObject trimBoth ] ])
		ifTrue: [ ^ nil ].
	^ self refusalText
]

{ #category : 'accessing' }
GtLPathSettingType >> refusalText [
	^ 'not an absolute path'
]

{ #category : 'converting' }
GtLPathSettingType >> valueFrom: aString [
	| aPath |
	aPath := super valueFrom: aString.
	(aPath isNil or: [ self accepts: aPath ])
		ifFalse: [ self error: self expectedText , ', not ' , aPath ].
	^ aPath
]
