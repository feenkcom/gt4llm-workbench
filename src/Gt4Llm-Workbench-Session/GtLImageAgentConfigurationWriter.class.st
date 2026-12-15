"
I write an agent configuration from inside the session image: given a GtLAgentConfigurationContext, I answer contributions as data (GtLAgentFileContribution, GtLClaudeSettingsEntry, GtLClaudeSettingsListEntry), and GtLWriteAgentConfigurationStep plans and writes them at every start. A client subclasses me (or GtLRenderedFolderConfigurationWriter) in its own package and declares its own type; the spec bootstraps that package into a fresh image.
"
Class {
	#name : 'GtLImageAgentConfigurationWriter',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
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
