"
I am the setting of the setup types a workbench offers for one agent kind, made from the kind ({{gtMethod:GtLAgentKind class>>#setupTypesSettingKey}}), which gives my key, label and description.

So a kind with setup types gets its setting without a new accessor of the settings: {{gtMethod:GtLWorkbenchSettings class>>#all}} adds one of me for each kind that has a key, and my value lives in the settings under my key ({{gtMethod:GtLWorkbenchSettings>>#setupTypesOf:}}). My type is {{gtClass:GtLSetupTypesSettingType}}; a typed name the kind does not know is accepted when my value holds it already, read from the file.
"
Class {
	#name : 'GtLSetupTypesSetting',
	#superclass : 'GtLWorkbenchSetting',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSetupTypesSetting class >> forAgentKind: anAgentKindClass [
	^ self
		key: anAgentKindClass setupTypesSettingKey
		label: anAgentKindClass setupTypesSettingLabel
		type: (GtLSetupTypesSettingType agentKind: anAgentKindClass)
		description: anAgentKindClass setupTypesSettingDescription
]

{ #category : 'accessing' }
GtLSetupTypesSetting >> agentKindClass [
	^ type agentKindClass
]

{ #category : 'private' }
GtLSetupTypesSetting >> value: theNamesOrNil in: aSettings [
	aSettings setupTypesOf: self agentKindClass put: theNamesOrNil
]

{ #category : 'private' }
GtLSetupTypesSetting >> valueFrom: aString in: aSettings [
	^ type valueFrom: aString keeping: (self valueIn: aSettings)
]

{ #category : 'private' }
GtLSetupTypesSetting >> valueIn: aSettings [
	^ aSettings setupTypesOf: self agentKindClass
]
