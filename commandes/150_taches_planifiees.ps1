[pscustomobject]@{
    Id         = 'taches_planifiees'
    Libelle    = 'Lister les taches planifiees actives et le resultat de leur derniere execution'
    Type       = 'Lecture'
    Prerequis  = 'ScheduledTasks'
    MotsCles   = @{
        '\btaches?\b'     = 2
        '\bplanifi'       = 3
        '\bscheduled?\b'  = 3
        '\bcron\b'        = 2
    }
    Exemples   = @('quelles sont les taches planifiees', 'liste les taches planifiees', 'montre les scheduled tasks')
    Parametres = @()
    Action     = {
        param($P)
        Get-ScheduledTask | Where-Object State -ne 'Disabled' | Get-ScheduledTaskInfo |
            Sort-Object TaskName | Select-Object TaskName, LastRunTime, LastTaskResult, NextRunTime
    }
}