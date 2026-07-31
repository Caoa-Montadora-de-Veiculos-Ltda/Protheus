#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF036
    Monitor de limite de crédito - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    @see 
		Manual técnico Floor Plan
		Configurações para Análise/Bloqueio de Crédito: https://tdn.totvs.com/pages/releaseview.action?pageId=225950030
/*/
User Function ZFATF036()

Local oBrwZFATF036 		:= Nil											   As Object
Local cTitulo       := "Monitor de Limite de Crédito"                  As Character // Titulo do monitor
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) As Character // GAP474 - ANAPOLIS
Local nTotalSaldo   := 0                                               As Numeric  	// Total do saldo disponível
Local nTotalLimite  := 0                                               As Numeric
Local nTotalFatura  := 0                                               As Numeric
Local cCabecalho    := ""                                              As Character

Begin Sequence

    If !(FwxFilial("ZB0") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

        FWAlertWarning("Filial não autorizada para essa rotina","ZFATF036")
        Break

    EndIf

    // Calcula o total de saldo disponível somando todos os registros da ZB0
    DbSelectArea("ZB0")
    ZB0->(DbSetOrder(1))
    ZB0->(DbGoTop())

    While ZB0->(!EOF())

        nTotalSaldo  += ZB0->ZB0_SALDO
        nTotalLimite += ZB0->ZB0_LIMITE
        nTotalFatura += ZB0->ZB0_FATURA
        ZB0->(DbSkip())

    EndDo

    cCabecalho :=	"Total Limite: R$ "   + Transform(nTotalLimite, "@E 999,999,999.99") + "  |  " + ;
              		"Total Faturado: R$ " + Transform(nTotalFatura, "@E 999,999,999.99") + "  |  " + ;
             		"Saldo Disponível: R$ " + Transform(nTotalSaldo, "@E 999,999,999.99")

	ZB0->(DbGoTop())  // Reposiciona no primeiro registro para o browse

    oBrwZFATF036 := FWMBrowse():New()

    // Configuracoes do browse principal
    oBrwZFATF036:SetAlias("ZB0")
    oBrwZFATF036:SetDescription(cTitulo + "  |  " + cCabecalho)

    // Configuracoes adicionais do browse
    oBrwZFATF036:DisableDetails()
    oBrwZFATF036:SetAmbiente(.F.)
    oBrwZFATF036:SetWalkThru(.F.)
    oBrwZFATF036:ForceQuitButton()

    // Legenda
    oBrwZFATF036:AddLegend( "ZB0->ZB0_BLOQUE == '1' " , "DISABLE" , OemToAnsi("Bloqueado por Crédito") )
    oBrwZFATF036:AddLegend( "ZB0->ZB0_BLOQUE == '2' " , "ENABLE"  , OemToAnsi("Saldo Disponível")      )

    oBrwZFATF036:AddButton("Montar Lote", { || U_ZFATF039( )/*ValidaBlqCli()*/ },,,, .F., 2 )

    oBrwZFATF036:Refresh(.T.)
    oBrwZFATF036:Activate()

	FreeObj(oBrwZFATF036)

End Sequence

Return

/*/{Protheus.doc} ValidaBlqCli
    Valida se o cliente está bloqueado por crédito
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    @see 
		Manual técnico Floor Plan
		Configurações para Análise/Bloqueio de Crédito: https://tdn.totvs.com/pages/releaseview.action?pageId=225950030
/*/
Static Function ValidaBlqCli()

Local cGrpMon := ZB0->ZB0_GRPMON

// Garante que está na área correta
DbSelectArea("ZB0")

If ZB0->ZB0_BLOQUE == '1'

    FWAlertWarning("Cliente bloqueado por crédito. Operação não permitida.", "Atenção")
    Return
    
EndIf

FwMsgRun(, { | _oSay | U_SelNotas(cGrpMon) }, "Localizando Notas Fiscais do Grupo Econômico", "Aguarde..." )

Return
