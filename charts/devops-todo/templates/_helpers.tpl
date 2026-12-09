{{- define "devops-todo.imagePullSecrets" -}}
{{- $pullSecrets := .Values.imagePullSecrets | default (list) }}
{{- with .Values.registryPullSecret }}
{{- $pullSecret := dict "name" . }}
{{- if not (has $pullSecret $pullSecrets) }}
{{- $pullSecrets = append $pullSecrets $pullSecret }}
{{- end }}
{{- end }}
{{- with $pullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}
