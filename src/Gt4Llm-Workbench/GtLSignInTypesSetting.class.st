"
I am the setting of the setup types a workbench offers for one agent kind (GtLAgentKind class>>#signInTypesSettingKey): the sign-in types of Codex, the Claude settings the workbench can write for a Claude Code session (claudeSignInTypes). I am made from the kind, which gives my label and description, so that a kind with such types gets its setting without a new accessor: my value lives in the settings' signInTypes, under my key. GtLWorkbenchSettings class>>#all adds one of me for each registered kind that has a key.
"
Class {
	#name : 'GtLSignInTypesSetting',
	#superclass : 'GtLWorkbenchSetting',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLSignInTypesSetting class >> forAgentKind: anAgentKindClass [
	^ self
		key: anAgentKindClass signInTypesSettingKey
		label: anAgentKindClass signInTypesSettingLabel
		type: (GtLSignInTypesSettingType agentKind: anAgentKindClass)
		description: anAgentKindClass signInTypesSettingDescription
]

{ #category : 'accessing' }
GtLSignInTypesSetting >> agentKindClass [
	^ type agentKindClass
]

{ #category : 'private' }
GtLSignInTypesSetting >> value: theNamesOrNil in: aSettings [
	aSettings signInTypesOf: self agentKindClass put: theNamesOrNil
]

{ #category : 'private' }
GtLSignInTypesSetting >> valueFrom: aString in: aSettings [
	^ type valueFrom: aString keeping: (self valueIn: aSettings)
]

{ #category : 'private' }
GtLSignInTypesSetting >> valueIn: aSettings [
	^ aSettings signInTypesOf: self agentKindClass
]
