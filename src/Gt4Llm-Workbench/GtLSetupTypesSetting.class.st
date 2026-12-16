"
I am the setting of the setup types a workbench offers for one agent kind (GtLAgentKind class>>#setupTypesSettingKey): the sign-in types of Codex, the Claude settings the workbench can write for a Claude Code session (claudeSignInTypes). I am made from the kind, which gives my label and description, so that a kind with such types gets its setting without a new accessor: my value lives in the settings' setupTypes, under my key. GtLWorkbenchSettings class>>#all adds one of me for each registered kind that has a key.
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
