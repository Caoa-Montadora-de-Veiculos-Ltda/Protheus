#include "totvs.ch"

/*/{Protheus.doc} MA020ROT
Adiciona mais opções ao menu 
@type  Function
@author Wanderley Silva	
@since 12/03/2025
@history 14/09/2026 ,Plinio Ribeiro ,Validacao de usuario Bloqueio Adm. (ID 006)
@history 02/10/2025;Wanderley M Silva;GAP Replicar Bancos para Lojas
@see https://tdn.totvs.com/pages/releaseview.action?pageId=6087598
/*/
User Function MA020ROT()

    Local aRotUser := {}//Define Array contendo as Rotinas a executar do programa     

    aAdd( aRotUser, {"*Replicar Bancos e forma de pagamento","U_F0200510(SA2->A2_COD)"             , 0 , 4, 0, Nil } )
    aAdd( aRotUser, {"*Audit Trail"                         ,"U_ZGENAUDIT('SA2', SA2->(RECNO()))"  , 0 , 4, 0, Nil } )

    If RetCodUsr() $ SuperGetMV("FS_C010061",.F.,"")
        aAdd( aRotUser, {"Bloqueio Adm CAOA"                ,"U_F0100610()"                        , 0 , 2, 0, Nil } ) //Denis Rodrigues - 05-07-2026 - GAP006
    EndIf

Return (aRotUser)
