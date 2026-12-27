"
I am the start or the end of an operation that launches or resumes an agent, so that a Beacon log shows the agents' launches apart from the other operations.

I am an operation signal ({{gtClass:GtLOperationSignal}}) of the kinds New conversation and Continue the conversation (launchAgent, resumeAgent): the workbench's Beacon observer makes me for those kinds ({{gtMethod:GtLWorkbench>>#startBeaconObserver}}).
"
Class {
	#name : 'GtLLaunchSignal',
	#superclass : 'GtLOperationSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}
