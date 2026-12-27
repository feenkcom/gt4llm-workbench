"
I am the agent conventions of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples: my Claude Code trust key of a folder differs from the folder's native path.

I am a {{gtClass:GtLAgentConventions}} with only {{gtMethod:GtLExampleOtherConventions>>#claudeTrustKeyFor:}} changed: the key is the folder's full name with forward slashes, not its native `C:\` path ({{gtMethod:GtLAgentConventions>>#claudeTrustKeyFor:}} answers the native path). So {{gtMethod:GtLWorkbenchHostExamples>>#createAndLaunchOnAnotherHostWriteNoPosixScript}} sees that the workbench asks its host how the agent names a trusted folder.
"
Class {
	#name : 'GtLExampleOtherConventions',
	#superclass : 'GtLAgentConventions',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'claude' }
GtLExampleOtherConventions >> claudeTrustKeyFor: aDirectory [
	^ aDirectory fullName copyReplaceAll: '\' with: '/'
]
