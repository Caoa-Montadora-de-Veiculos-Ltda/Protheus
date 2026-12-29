#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"

User Function F040BUT()    
    Local aArea := GetArea()
    Local aButtons := {}
     
    aAdd(aButtons, {"BUDGETY", {|| U_EVSCAMPO() } , "Bloq/Desbloq ou Outros Campos" } )

    //Proteção de erro - Ronaldo Dantas - QA 05/08/2026 - ID 236
    If FindFunction("U_F0123610") 
        If U_F0123610() //Edson Bella - 03/08/2026 - ID 236
            aAdd(aButtons,{'S4WB011N',{ || U_F0123610('FINA665')},'Consulta Cadastro de Viagem'})    
        EndIf
        If U_F0123610() //Edson Bella - 03/08/2026 - ID 236
            aAdd(aButtons,{'S4WB011N',{ || U_F0123610('FINA677')},'Consulta Prestacao de Contas'})
        EndIf
    EndIf    
     
    RestArea(aArea)

Return aButtons
