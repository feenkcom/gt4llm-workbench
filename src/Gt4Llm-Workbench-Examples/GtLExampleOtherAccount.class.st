"
I am the account service of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples: my private folder has a fixed name.

I am a {{gtClass:GtLAccountService}} whose {{gtMethod:GtLExampleOtherAccount>>#privateDirectoryName}} (the folder of files with secret values, under the temporary folder) does not depend on the USER variable of the machine that runs the example. It is read only by an environment that is given no private folder of its own; the examples' fake environment ({{gtMethod:GtLWorkbenchExamples>>#fakeEnvironmentWithHome:host:}}) gives one, so it does not ask me.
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
