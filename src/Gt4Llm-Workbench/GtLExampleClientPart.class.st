"
I am a client-shaped configuration part for examples (GtLAgentConfigurationPart): I write .claude/client-scope.md, a workbench-owned file, as a client's scopes or preferences would. A client does the same with a subclass of GtLAgentConfigurationPart that has a jsonType and writes its files in writeTo:for:, and a profile selects the part.
"
Class {
	#name : 'GtLExampleClientPart',
	#superclass : 'GtLAgentConfigurationPart',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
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
