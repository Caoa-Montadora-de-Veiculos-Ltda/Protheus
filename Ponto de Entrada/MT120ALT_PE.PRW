#Include "Totvs.ch"

Static __lPosIncl := .F.

/*/{Protheus.doc} MT120ALT	
Valida o registro do PC e retorna andamento do processo .

@type       User Function
@version    2.0
@author     Cleyton
@since      28/04/2025
@update     Rafael Riego, permitir que o usuário que tenha mais de um grupo (e que seja do grupo do pedido) realize alterações
@return     logical, verdadeiro caso possa alterar o pedido de compra
/*/
User Function MT120ALT() As Logical

    Local lExecuta As Logical

    lExecuta := .T.

    //Gap Id 226 - Troca de Origens
    lExecuta := IIf(FindFunction("U_F0122604"), U_F0122604(), .T.)

    //Id 200 - Gap 035 -  Quando registro cancelado (C7_XSTATUS = 1) só seguir quando for visualização/inclusão/cópia 
    If lExecuta .And. Paramixb[1] != 2 .And. !Paramixb[1] == 3 .And. !lCop
        lExecuta :=  IIf(FindFunction("U_F0103504"), U_F0103504(), .T.)
    EndIf

    If lExecuta
        If Paramixb[1] == 4  // Alteração
            If !(Empty(SC7->C7_GRUPCOM)) .And. !(lExecuta := VrfGrpComp(SC7->C7_GRUPCOM, RetCodUsr()))
                If IsBlind()
                    Help(Nil, Nil, "Pedido Em Elaboração", Nil, "Usuário não pertence ao grupo de compras",;
                        1, 0, Nil, Nil, Nil, Nil, Nil, {""})
                Else
                    MsgStop("Usuario não pertence ao grupo de compras.")
                EndIf
            EndIf
        ElseIf Paramixb[1] == 3
            If __lPosIncl //Id 139 - Não abrir a tela novamente após a primeira inclusão
                lExecuta    := .F.
                __lPosIncl  := .F.
            EndIf
        EndIf
    EndIf

Return lExecuta

/*/{Protheus.doc} VrfGrpComp	
Verifica se o usuário atual pertence ao grupo de compras do pedido.

@type       User Function
@author     Rafael Riego
@since      28/08/2025
@param      cGrupo, character, grupo de compras
@param      cUser, character, usuário que será verificado
@return     logical, verdadeiro caso pertença ao grupo
/*/
Static Function VrfGrpComp(cGrupo As Character, cUser As Character) As Logical

    Local cQuery As Character

    cQuery := " SELECT COUNT(0) OK "
    cQuery += " FROM " + RetSQLName("SAJ") + " SAJ"
    cQuery += " WHERE 1=1 "
    cQuery +=   " AND SAJ.D_E_L_E_T_ = ? "
    cQuery +=   " AND SAJ.AJ_GRCOM = ? "
    cQuery +=   " AND SAJ.AJ_USER = ? "

Return !(Empty(MpSysExecScalar(cQuery, "OK", {" ", cGrupo, cUser})))

/*/{Protheus.doc} F0113901	
Seta a variável estática conforme parâmetro.
@project    Id 139
@type       User Function
@author     Rafael Riego
@since      12/09/2025
@param      lSetVar, logical, conteúdo atribuído a variável __lPosIncl
/*/
User Function F0113901(lSetVar As Logical)
    Default lSetVar := .T.
    __lPosIncl := lSetVar
Return Nil
