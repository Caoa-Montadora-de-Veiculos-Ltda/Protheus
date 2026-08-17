#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

/*/{Protheus.doc} ZFATF037
    Grava os logs e Status das integrações do SAFRA - Projeto Floor Plan - CAOA
    @type user function
    @author Victor Gisoldi Matos
    @since 06/03/2025
    @version 1.0
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example        
    @see Manual técnico Floor Plan
/*/
User Function ZFATF037()

Local cTitulo	:= "Logs de integração - Floor Plan"								// Titulo do monitor
Local _cGrpMot	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character	// GAP474 - ANAPOLIS
Local oBrwZFATF037 		:= Nil

Begin Sequence

	If !(FwxFilial("ZB2") $ _cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF037")
		Break
		
	EndIf

	DbSelectarea("ZB2")
	ZB2->(DbSetOrder(1))
    oBrwZFATF037 := FWMBrowse():New()

	// Configuracoes do browse principal
	oBrwZFATF037:SetAlias("ZB2")
	oBrwZFATF037:SetDescription(cTitulo)

	// Configuracoes adicionais do browse
	oBrwZFATF037:DisableDetails()
	oBrwZFATF037:SetAmbiente(.F.)
	oBrwZFATF037:SetWalkThru(.F.)
	oBrwZFATF037:ForceQuitButton()    

	// Botao para processar o calculo da Sugestao de compras
	oBrwZFATF037:AddButton("Processar Limite de Crédito"   , { || FwMsgRun( , { | _oSay | U_ZFATF032() , oBrwZFATF037:Refresh(.T.) } , "Processando Limite de Crédito", "Aguarde..."	   ) } ,,,, .F. , 2 )
	oBrwZFATF037:AddButton("Processar Retorno de Faturamento" , { || FwMsgRun( , { | _oSay | U_ZFATF033() , oBrwZFATF037:Refresh(.T.) } , "Processando Retorno de Faturamento", "Aguarde..." ) } ,,,, .F. , 2 )
	oBrwZFATF037:AddButton("Processar Retorno de Pagamento" , { || FwMsgRun( , { | _oSay | U_ZFATF040() , oBrwZFATF037:Refresh(.T.) } , "Processando Retorno de Pagamento", "Aguarde..." ) } ,,,, .F. , 2 )
	oBrwZFATF037:AddButton("Processar Liquidações Diárias" , { || FwMsgRun( , { | _oSay | U_ZFATF034() , oBrwZFATF037:Refresh(.T.) } , "Processando Liquidações Diárias", "Aguarde..."	   ) } ,,,, .F. , 2 )

	oBrwZFATF037:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	oBrwZFATF037:Activate() 		// Exibe o browse

End Sequence

Return 
