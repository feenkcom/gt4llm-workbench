"
I am a step that acts on the run Prepare launch made earlier in the same plan.

{{gtMethod:GtLAgentRunAction class>>#launchStep:}} gives me a reference to the output launchId of that step, so the run is found when I run, not when the plan is made. My subclasses are the run modes' start steps: {{gtClass:GtLProvisionAcpAdapterAction}}, {{gtClass:GtLStartAcpSessionAction}} and {{gtClass:GtLWaitForAcpSessionAction}} for ACP, {{gtClass:GtLStartAgentProcessAction}} and {{gtClass:GtLWaitForAgentProcessAction}} for a Terminal or detached launch.
"
Class {
	#name : 'GtLAgentRunAction',
	#superclass : 'GtLAgentAction',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'testing' }
GtLAgentRunAction class >> isAbstract [
	^ self == GtLAgentRunAction
]

{ #category : 'instance creation' }
GtLAgentRunAction class >> launchStep: anIndex [
	"An action on the run that the step anIndex of the same plan prepared (its output launchId)."

	^ self
		with: (Dictionary new
				at: 'launchId' put: (GtLOutputReference step: anIndex key: 'launchId');
				yourself)
]

{ #category : 'declaring' }
GtLAgentRunAction class >> parameters [
	^ {GtLActionParameter named: #launchId kind: #string}
]
