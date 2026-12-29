"
I am the type of a folder setting that an agent uses wherever it runs, such as the Claude folder: an absolute path, as {{gtClass:GtLPathSettingType}} takes, or `~` and `~/…` for the agent home ({{gtMethod:GtLHomePathSettingType>>#accepts:}}).
"
Class {
	#name : 'GtLHomePathSettingType',
	#superclass : 'GtLPathSettingType',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLHomePathSettingType >> accepts: aPath [
	^ (GtLClaudeFolder isTypedPathInHome: aPath) or: [ super accepts: aPath ]
]

{ #category : 'accessing' }
GtLHomePathSettingType >> expectedText [
	^ 'an absolute path, or ~/… inside the agent home'
]

{ #category : 'accessing' }
GtLHomePathSettingType >> name [
	^ 'path (absolute, or ~/… in the agent home)'
]

{ #category : 'accessing' }
GtLHomePathSettingType >> refusalText [
	^ 'not an absolute path or ~/… inside the agent home'
]
