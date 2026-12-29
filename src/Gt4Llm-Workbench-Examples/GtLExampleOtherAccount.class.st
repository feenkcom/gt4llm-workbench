"
I am the account service of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples: my private folder has a fixed name.

I am a {{gtClass:GtLAccountService}} whose {{gtMethod:GtLExampleOtherAccount>>#privateDirectoryName}} (the folder of files with secret values, under the temporary folder) does not depend on the USER variable of the machine that runs the example. The workbench asks the host's account for that name only when its system was given no private folder ({{gtMethod:GtLWorkbenchSystem>>#privateDirectory}}). The examples' fake environment gives one ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}), so only an example that builds the system of this host without that environment asks me.
"
Class {
	#name : 'GtLExampleOtherAccount',
	#superclass : 'GtLAccountService',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleOtherAccount >> privateDirectoryName [
	^ 'gtl-workbench-other'
]
