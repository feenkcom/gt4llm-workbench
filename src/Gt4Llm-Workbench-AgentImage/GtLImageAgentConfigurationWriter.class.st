"
I am a writer of the agent configuration that runs in the agent image, the kind of object a work session's spec names for its writer step.

Given a {{gtClass:GtLAgentConfigurationContext}}, a writer answers what it wants in the agent folder as data ({{gtMethod:GtLImageAgentConfigurationWriter>>#contributionsIn:}}): files ({{gtClass:GtLAgentFileContribution}}) and settings keys ({{gtClass:GtLClaudeSettingsEntry}}, {{gtClass:GtLClaudeSettingsListEntry}}). It writes nothing itself: the startup step {{gtClass:GtLWriteAgentConfigurationAction}} plans the contributions with the writer's own record and applies them at every start, once the services are bound, so that the configuration names the ports the image really bound.

The built-in writer is {{gtClass:GtLWorkbenchConfigurationWriter}}. A client writes its own in its own package, as a subclass of me or of {{gtClass:GtLRenderedFolderConfigurationWriter}}, with a type of its own (I am a {{gtClass:GtLTypedRecord}}); a spec that names it brings that package into the agent image.
"
Class {
	#name : 'GtLImageAgentConfigurationWriter',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLImageAgentConfigurationWriter class >> isAbstract [
	^ self == GtLImageAgentConfigurationWriter
]

{ #category : 'persistence' }
GtLImageAgentConfigurationWriter class >> jsonRole [
	^ #agentConfigurationWriter
]

{ #category : 'writing' }
GtLImageAgentConfigurationWriter >> contributionsIn: aContext [
	"The files (GtLAgentFileContribution) and settings keys (GtLClaudeSettingsEntry, GtLClaudeSettingsListEntry) I want in the agent folder of aContext."

	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLImageAgentConfigurationWriter >> writesBuiltInConfiguration [
	"Answers true for a writer of the workbench's built-in configuration (hooks, settings keys, parts) in the agent image."

	^ false
]
