"
I am a client-shaped configuration part for examples: I write `.claude/client-scope.md` into an agent folder, as a client's scopes or preferences would.

A client adds a part the same way: a subclass of {{gtClass:GtLAgentConfigurationPart}} with a jsonType (the name of its type in session.json) that writes its files, as workbench-owned files, in {{gtMethod:GtLExampleClientPart>>#writeTo:for:}}; a profile then selects the part. Used by {{gtMethod:GtLWorkSessionAgentFolderExamples>>#newAgentFolderGetsSkillsSubAgentsRulesSettingsAndAClientPart}}, {{gtMethod:GtLWorkbenchWorkerExportExamples>>#workbenchAgentFolderGetsTheProfilesParts}} and {{gtClass:GtLWorkbenchScriptingExamples}} (a request configured part by part).
"
Class {
	#name : 'GtLExampleClientPart',
	#superclass : 'GtLAgentConfigurationPart',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLExampleClientPart class >> jsonType [
	^ 'example.client'
]

{ #category : 'accessing' }
GtLExampleClientPart >> label [
	^ 'Client scope'
]

{ #category : 'writing' }
GtLExampleClientPart >> writeTo: anAgentFolder for: anAgentKind [
	^ anAgentFolder
		writeOwnedFile: '.claude/client-scope.md'
		contents: '# Scope' , String lf , 'Only the packages of the client.'
]
